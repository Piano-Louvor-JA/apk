package com.louvorja.louvorja_piano_mobile

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.PictureInPictureParams
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.BitmapFactory
import android.os.Build
import android.support.v4.media.MediaMetadataCompat
import android.support.v4.media.session.MediaSessionCompat
import android.support.v4.media.session.PlaybackStateCompat
import androidx.core.app.NotificationCompat
import androidx.media.app.NotificationCompat.MediaStyle
import java.net.URL
import java.util.concurrent.Executors

object MediaSessionController {

    private const val CHANNEL_ID = "louvorja_playback"
    const val NOTIF_ID = 20260820
    private const val ACT_PLAY = "app.louvorja.MEDIA_PLAY"
    private const val ACT_PAUSE = "app.louvorja.MEDIA_PAUSE"
    private const val ACT_PREV = "app.louvorja.MEDIA_PREV"
    private const val ACT_NEXT = "app.louvorja.MEDIA_NEXT"
    private const val ACT_STOP = "app.louvorja.MEDIA_STOP"
    private const val ACT_DISMISS = "app.louvorja.MEDIA_DISMISS"

    private var session: MediaSessionCompat? = null
    private var nMgr: NotificationManager? = null
    private var ctx: Context? = null
    private var isPlaying = false
    private var posMs = 0L
    private var lastPipSentPlaying: Boolean? = null
    private var durMs = 0L
    private var trackTitle = ""
    private var trackAlbum = ""
    private var artBitmap: android.graphics.Bitmap? = null
    private var artSource: String? = null
    private var labels: Map<String, String> = emptyMap()
    private var canPrevious = true
    private var canNext = true
    private var canStop = false
    private var canSeek = true
    /// Há mídia para mostrar: sem isto, um estado atrasado reabriria a
    /// notificação depois de parar.
    private var visible = false
    private val ex = Executors.newSingleThreadExecutor()

    /// Callbacks que Dart registra uma vez.
    var onPlayPause: ((Boolean) -> Unit)? = null
    var onPrev: (() -> Unit)? = null
    var onNext: (() -> Unit)? = null
    var onStop: (() -> Unit)? = null
    var onSeek: ((Long) -> Unit)? = null
    var onDismiss: (() -> Unit)? = null

    fun init(context: Context) {
        if (session != null) return // já iniciada (idempotente)
        ctx = context
        nMgr = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        createChannel(context)
        session = MediaSessionCompat(context, "LouvorJa").apply {
            isActive = true
            // SPEC 13 (apk#132): PlaybackState INICIAL obrigatório — sem ele
            // `dumpsys media_session` mostra state=null e o sistema NÃO roteia
            // os botões do PiP/lock pra sessão (o PiP do One UI ignora
            // RemoteActions e sessões sem estado).
            setPlaybackState(
                PlaybackStateCompat.Builder()
                    .setActions(
                        PlaybackStateCompat.ACTION_PLAY or
                            PlaybackStateCompat.ACTION_PAUSE or
                            PlaybackStateCompat.ACTION_SKIP_TO_PREVIOUS or
                            PlaybackStateCompat.ACTION_SKIP_TO_NEXT or
                            PlaybackStateCompat.ACTION_SEEK_TO
                    )
                    .setState(PlaybackStateCompat.STATE_PAUSED, 0L, 1f)
                    .build()
            )
            setCallback(object : MediaSessionCompat.Callback() {
                override fun onPlay() {
                    android.util.Log.d("LouvorPip", "session onPlay")
                    // Callbacks da página podem não estar setados (PiP sem
                    // página viva): cai no pokeDart, que roteia pro player
                    // global via Dart.
                    if (onPlayPause != null) onPlayPause?.invoke(true)
                    else MainActivity.pokeDart("mediaPlay")
                }
                override fun onPause() {
                    android.util.Log.d("LouvorPip", "session onPause")
                    if (onPlayPause != null) onPlayPause?.invoke(false)
                    else MainActivity.pokeDart("mediaPause")
                }
                override fun onSkipToPrevious() {
                    android.util.Log.d("LouvorPip", "session onSkipToPrevious")
                    if (onPrev != null) onPrev?.invoke()
                    else MainActivity.pokeDart("mediaPrev")
                }
                override fun onSkipToNext() {
                    android.util.Log.d("LouvorPip", "session onSkipToNext")
                    if (onNext != null) onNext?.invoke()
                    else MainActivity.pokeDart("mediaNext")
                }
                override fun onStop() { this@MediaSessionController.onStop?.invoke() }
                override fun onSeekTo(pos: Long) { onSeek?.invoke(pos) }
                override fun onCustomAction(action: String?, extras: android.os.Bundle?) {
                    if (action == ACT_STOP) this@MediaSessionController.onStop?.invoke()
                }
            })
        }
        val filter = IntentFilter().apply {
            addAction(ACT_PLAY); addAction(ACT_PAUSE)
            addAction(ACT_PREV); addAction(ACT_NEXT)
            addAction(ACT_STOP); addAction(ACT_DISMISS)
        }
        // SPEC 13 (apk#132): receiver DINÂMICO com RECEIVER_EXPORTED.
        //
        // Provas no dumpsys (12:44/13:22):
        //  - NOT_EXPORTED: broadcast "skipped by policy" (One UI não entrega
        //    cross-app pra receiver não exportado);
        //  - receiver de MANIFEST: mesmo bloqueio ("Background execution not
        //    allowed" com app em PiP/background).
        // Receiver dinâmico EXPORTED é entregue com o processo vivo — e em
        // PiP o processo está vivo. As actions são namespaced; spoofing de
        // outro app no máximo pausa/retoma o player (sem dado sensível).
        if (Build.VERSION.SDK_INT >= 33)
            context.registerReceiver(receiver, filter, Context.RECEIVER_EXPORTED)
        else
            @Suppress("DEPRECATION")
            context.registerReceiver(receiver, filter)
    }

    fun setMetadata(
        title: String, album: String, artUrl: String?, durationMs: Long,
        labels: Map<String, String>,
    ) {
        trackTitle = title; trackAlbum = album; durMs = durationMs
        this.labels = labels
        visible = true
        val source = artUrl?.takeIf { it.isNotBlank() }
        if (source != artSource) {
            artSource = source
            artBitmap = null
            if (source != null) loadArt(source)
        }
        publishMetadata()
        postNotification()
    }

    private fun publishMetadata() {
        val b = MediaMetadataCompat.Builder()
            .putString(MediaMetadataCompat.METADATA_KEY_TITLE, trackTitle)
            .putString(MediaMetadataCompat.METADATA_KEY_ARTIST, trackAlbum)
            .putString(MediaMetadataCompat.METADATA_KEY_ALBUM, trackAlbum)
            .putLong(MediaMetadataCompat.METADATA_KEY_DURATION, durMs)
        artBitmap?.let { b.putBitmap(MediaMetadataCompat.METADATA_KEY_ALBUM_ART, it) }
        session?.setMetadata(b.build())
    }

    /// Capa em segundo plano; uma faixa nova no meio do caminho a descarta.
    private fun loadArt(source: String) {
        ex.execute {
            val bmp = try {
                URL(source).openStream().use { BitmapFactory.decodeStream(it) }
            } catch (_: Exception) { null } ?: return@execute
            android.os.Handler(android.os.Looper.getMainLooper()).post {
                if (source != artSource) return@post
                artBitmap = bmp
                publishMetadata()
                postNotification()
            }
        }
    }

    fun setPlaybackState(
        playing: Boolean, positionMs: Long,
        canPrevious: Boolean, canNext: Boolean, canStop: Boolean,
        canSeek: Boolean, remote: Boolean,
    ) {
        isPlaying = playing; posMs = positionMs
        this.canPrevious = canPrevious; this.canNext = canNext
        this.canStop = canStop; this.canSeek = canSeek
        val state = if (playing) PlaybackStateCompat.STATE_PLAYING
                     else PlaybackStateCompat.STATE_PAUSED
        var actions = PlaybackStateCompat.ACTION_PLAY or
            PlaybackStateCompat.ACTION_PAUSE or
            PlaybackStateCompat.ACTION_PLAY_PAUSE
        if (canPrevious) actions = actions or PlaybackStateCompat.ACTION_SKIP_TO_PREVIOUS
        if (canNext) actions = actions or PlaybackStateCompat.ACTION_SKIP_TO_NEXT
        if (canSeek) actions = actions or PlaybackStateCompat.ACTION_SEEK_TO
        if (canStop) actions = actions or PlaybackStateCompat.ACTION_STOP
        val b = PlaybackStateCompat.Builder()
            .setActions(actions)
            .setState(state, positionMs, if (playing) 1f else 0f)
        // Android 13+: os botões saem da sessão, e "parar" só aparece como
        // ação personalizada.
        if (canStop) {
            b.addCustomAction(ACT_STOP, label("stop", "Parar"), R.drawable.ic_media_stop)
        }
        session?.setPlaybackState(b.build())
        ctx?.let { MediaPlaybackService.holdConnection(it, remote, playing) }
        postNotification()
        // PiP RemoteActions são uma fotografia dos parâmetros. Reenvia ao
        // sistema SÓ na transição PLAY↔PAUSE (posição/segundo não muda os
        // ícones — reenviar a cada tick custa IPC e o One UI derruba).
        if (playing != lastPipSentPlaying) {
            lastPipSentPlaying = playing
            MainActivity.refreshPipActions?.invoke()
        }
    }

    private fun label(key: String, fallback: String) = labels[key] ?: fallback

    fun hide() {
        visible = false
        nMgr?.cancel(NOTIF_ID)
    }

    fun release(c: Context) {
        nMgr?.cancel(NOTIF_ID)
        session?.isActive = false; session?.release(); session = null
        try { c.unregisterReceiver(receiver) } catch (_: Exception) {}
    }

    /// Ações para PiP (Android 12+).
    fun remoteActions(): java.util.ArrayList<android.app.RemoteAction> {
        val c = ctx ?: return java.util.ArrayList()
        val list = java.util.ArrayList<android.app.RemoteAction>()
        list.add(android.app.RemoteAction(
            android.graphics.drawable.Icon.createWithResource(c, android.R.drawable.ic_media_previous),
            "Anterior", "Verso anterior",
            PendingIntent.getBroadcast(c, 1, Intent(ACT_PREV), PendingIntent.FLAG_IMMUTABLE)))
        val (playIcon, playAct, playLabel) = if (isPlaying)
            Triple(android.R.drawable.ic_media_pause, ACT_PAUSE, "Pausar")
        else
            Triple(android.R.drawable.ic_media_play, ACT_PLAY, "Play")
        list.add(android.app.RemoteAction(
            android.graphics.drawable.Icon.createWithResource(c, playIcon),
            playLabel, playLabel,
            PendingIntent.getBroadcast(c, 2, Intent(playAct), PendingIntent.FLAG_IMMUTABLE)))
        list.add(android.app.RemoteAction(
            android.graphics.drawable.Icon.createWithResource(c, android.R.drawable.ic_media_next),
            "Próximo", "Próximo verso",
            PendingIntent.getBroadcast(c, 3, Intent(ACT_NEXT), PendingIntent.FLAG_IMMUTABLE)))
        return list
    }

    // -- interno --

    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(c: Context, i: Intent) {
            android.util.Log.d("LouvorPip", "receiver action=${i.action}")
            when (i.action) {
                ACT_PLAY -> dispatchAction(i.action)
                ACT_PAUSE -> dispatchAction(i.action)
                ACT_PREV -> dispatchAction(i.action)
                ACT_NEXT -> dispatchAction(i.action)
                ACT_STOP -> onStop?.invoke()
                ACT_DISMISS -> onDismiss?.invoke()
            }
        }
    }

    /// Init idempotente (chamado antes de setar os params do PiP).
    fun ensureInit(context: Context) = init(context)

    /// Token da sessão pro PiP usar os botões da MediaSession (API 31+).
    /// MediaSessionCompat.Token.getToken() retorna Object (framework Token).
    fun sessionToken(): android.media.session.MediaSession.Token? {
        val s = session ?: return null
        @Suppress("UNCHECKED_CAST", "CAST_NEVER_SUCCEEDS")
        return s.sessionToken.getToken() as? android.media.session.MediaSession.Token
    }

    /// Dispatch único usado pelo MediaActionReceiver (manifest) — os
    /// callbacks podem não estar setados (página fechada): o handler padrão
    /// do Flutter Engine roteia pro player global.
    fun dispatchAction(action: String?) {
        android.util.Log.d("LouvorPip", "dispatchAction=$action hasPlayCb=${onPlayPause != null}")
        when (action) {
            ACT_PLAY -> {
                if (onPlayPause != null) onPlayPause?.invoke(true)
                else MainActivity.pokeDart("mediaPlay")
            }
            ACT_PAUSE -> {
                if (onPlayPause != null) onPlayPause?.invoke(false)
                else MainActivity.pokeDart("mediaPause")
            }
            ACT_PREV -> if (onPrev != null) onPrev?.invoke() else MainActivity.pokeDart("mediaPrev")
            ACT_NEXT -> if (onNext != null) onNext?.invoke() else MainActivity.pokeDart("mediaNext")
        }
    }

    private fun postNotification() {
        if (!visible) return
        nMgr?.notify(NOTIF_ID, buildNotification(ctx ?: return))
    }

    /// Notificação do serviço em primeiro plano: a mesma da mídia.
    fun serviceNotification(context: Context): Notification {
        init(context.applicationContext)
        return buildNotification(context.applicationContext)
    }

    private fun buildNotification(c: Context): Notification {
        val launch = c.packageManager.getLaunchIntentForPackage(c.packageName)
        val ci = launch?.let {
            PendingIntent.getActivity(c, 0, it, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        }
        fun broadcast(code: Int, action: String) =
            PendingIntent.getBroadcast(c, code, Intent(action), PendingIntent.FLAG_IMMUTABLE)

        val b = NotificationCompat.Builder(c, CHANNEL_ID)
            .setContentTitle(trackTitle)
            .setContentText(trackAlbum)
            .setSmallIcon(android.R.drawable.ic_media_play)
            .setLargeIcon(artBitmap)
            .setContentIntent(ci)
            .setDeleteIntent(broadcast(5, ACT_DISMISS))
            .setOngoing(isPlaying)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
        var count = 0
        fun action(icon: Int, text: String, code: Int, act: String) {
            b.addAction(icon, text, broadcast(code, act))
            count++
        }
        if (canPrevious) action(
            android.R.drawable.ic_media_previous, label("previous", "Anterior"), 1, ACT_PREV)
        if (isPlaying) action(
            android.R.drawable.ic_media_pause, label("pause", "Pausar"), 2, ACT_PAUSE)
        else action(
            android.R.drawable.ic_media_play, label("play", "Tocar"), 2, ACT_PLAY)
        if (canNext) action(
            android.R.drawable.ic_media_next, label("next", "Próxima"), 3, ACT_NEXT)
        if (canStop) action(
            R.drawable.ic_media_stop, label("stop", "Parar"), 4, ACT_STOP)
        b.setStyle(
            MediaStyle().setMediaSession(session?.sessionToken)
                .setShowActionsInCompactView(*IntArray(minOf(count, 3)) { it })
        )
        return b.build()
    }

    private fun createChannel(c: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(CHANNEL_ID, "Player", NotificationManager.IMPORTANCE_LOW)
                .apply { description = "Controles do player"; setShowBadge(false) }
            nMgr?.createNotificationChannel(ch)
            // Canal da antiga segunda notificação ("Hino em reprodução").
            nMgr?.deleteNotificationChannel("louvorja_media_playback")
        }
    }
}
