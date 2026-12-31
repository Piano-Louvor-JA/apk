package com.louvorja.louvorja_piano_mobile

import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.util.Log

/// Mantém o processo vivo enquanto há mídia na notificação (apk#132).
///
/// Sem serviço em primeiro plano, a Samsung congela o app em segundo plano
/// ("FreecessController: BG freezed") e nenhum botão responde. A notificação
/// do serviço é a própria notificação de mídia do MediaSessionController.
class MediaPlaybackService : Service() {

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // Obrigatório após startForegroundService, mesmo que já vá parar.
        val notification = MediaSessionController.serviceNotification(this)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                MediaSessionController.NOTIF_ID, notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
            )
        } else {
            startForeground(MediaSessionController.NOTIF_ID, notification)
        }
        started = true
        if (!wanted) end()
        // Recriado sem o app, não haveria nada para controlar.
        return START_NOT_STICKY
    }

    /// App fechado na lista de recentes: o player morre junto.
    override fun onTaskRemoved(rootIntent: Intent?) {
        wanted = false
        end()
        MediaSessionController.hide()
    }

    override fun onDestroy() {
        started = false
        releaseLocks()
        super.onDestroy()
    }

    private fun end() {
        @Suppress("DEPRECATION")
        stopForeground(true)
        stopSelf()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    companion object {
        private const val PAUSED_GRACE_MS = 10 * 60 * 1000L

        private var wanted = false
        private var started = false
        private var wakeLock: PowerManager.WakeLock? = null
        private var wifiLock: WifiManager.WifiLock? = null

        val active: Boolean get() = wanted

        fun start(context: Context) {
            wanted = true
            val i = Intent(context, MediaPlaybackService::class.java)
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(i)
                } else {
                    context.startService(i)
                }
            } catch (e: Exception) {
                // Android 12+: não inicia com o app já em segundo plano. A
                // notificação continua, sem a garantia de processo vivo.
                wanted = false
                Log.w("LouvorMedia", "serviço de mídia não iniciou", e)
            }
        }

        fun stop(context: Context) {
            wanted = false
            releaseLocks()
            // Parar antes do startForeground derruba o app: nesse caso o
            // próprio onStartCommand encerra.
            if (started) {
                context.stopService(Intent(context, MediaPlaybackService::class.java))
            }
        }

        /// Mídia no computador: com a tela apagada, a conexão do controle
        /// remoto segue viva enquanto toca e por alguns minutos após pausar.
        fun holdConnection(context: Context, remote: Boolean, playing: Boolean) {
            if (!remote) {
                releaseLocks()
                return
            }
            val app = context.applicationContext
            val wake = wakeLock ?: (app.getSystemService(Context.POWER_SERVICE) as PowerManager)
                .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "louvorja:remote-media")
                .apply { setReferenceCounted(false) }
                .also { wakeLock = it }
            if (playing) wake.acquire() else wake.acquire(PAUSED_GRACE_MS)
            val wifi = wifiLock ?: createWifiLock(app).also { wifiLock = it }
            if (!wifi.isHeld) wifi.acquire()
        }

        private fun createWifiLock(app: Context): WifiManager.WifiLock {
            val manager = app.getSystemService(Context.WIFI_SERVICE) as WifiManager
            // O modo novo (LOW_LATENCY) só vale com a tela acesa.
            @Suppress("DEPRECATION")
            val mode = WifiManager.WIFI_MODE_FULL_HIGH_PERF
            return manager.createWifiLock(mode, "louvorja:remote-media")
                .apply { setReferenceCounted(false) }
        }

        private fun releaseLocks() {
            wakeLock?.let { if (it.isHeld) it.release() }
            wifiLock?.let { if (it.isHeld) it.release() }
        }
    }
}
