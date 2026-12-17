package com.zephyrixel.kgmusic

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

internal class DownloadRuntimeChannel : FlutterPlugin {
    private var methods: MethodChannel? = null
    private var events: EventChannel? = null
    private var networkHandler: EventChannel.StreamHandler? = null
    private var reportServiceStopped: (() -> Unit)? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val app = binding.applicationContext
        val connectivity = app.getSystemService(ConnectivityManager::class.java) ?: return
        val messenger = binding.binaryMessenger

        fun unmeteredTransport(): Boolean {
            val network = connectivity.activeNetwork ?: return false
            val capabilities = connectivity.getNetworkCapabilities(network) ?: return false
            return capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) &&
                (capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) ||
                    capabilities.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET))
        }

        val channel = MethodChannel(messenger, "kgmusic/download_runtime")
        methods = channel
        reportServiceStopped = { channel.invokeMethod("backgroundStopped", null) }
        DownloadTransferService.onTimeoutReached = reportServiceStopped
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "wifiOrEthernet" -> result.success(unmeteredTransport())
                "setActive" -> {
                    val service = Intent(app, DownloadTransferService::class.java)
                    val active = call.arguments == true
                    try {
                        if (!active) {
                            app.stopService(service)
                        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            app.startForegroundService(service)
                        } else {
                            app.startService(service)
                        }
                        result.success(true)
                    } catch (_: IllegalStateException) {
                        // Android disallows a new foreground service from some
                        // background states. Retry when the activity resumes.
                        result.success(false)
                    } catch (_: SecurityException) {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }

        val handler = object : EventChannel.StreamHandler {
            private var listener: ConnectivityManager.NetworkCallback? = null

            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                val handler = Handler(Looper.getMainLooper())
                val callback = object : ConnectivityManager.NetworkCallback() {
                    private fun publish() {
                        handler.post {
                            if (listener === this) events.success(unmeteredTransport())
                        }
                    }
                    override fun onAvailable(network: Network) = publish()
                    override fun onLost(network: Network) = publish()
                    override fun onCapabilitiesChanged(network: Network, capabilities: NetworkCapabilities) = publish()
                }
                listener = callback
                try {
                    connectivity.registerDefaultNetworkCallback(callback)
                    events.success(unmeteredTransport())
                } catch (_: SecurityException) {
                    listener = null
                    events.success(false)
                }
            }

            override fun onCancel(arguments: Any?) {
                listener?.let { connectivity.unregisterNetworkCallback(it) }
                listener = null
            }
        }
        networkHandler = handler
        events = EventChannel(messenger, "kgmusic/download_network").also {
            it.setStreamHandler(handler)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        networkHandler?.onCancel(null)
        events?.setStreamHandler(null)
        methods?.setMethodCallHandler(null)
        if (DownloadTransferService.onTimeoutReached === reportServiceStopped) {
            DownloadTransferService.onTimeoutReached = null
        }
        reportServiceStopped = null
        networkHandler = null
        events = null
        methods = null
    }
}

/** Keeps user-started transfers alive with the app; the persistent queue is
 * resumed by Dart on next launch, not by silently restarting this service. */
class DownloadTransferService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            getSystemService(NotificationManager::class.java)?.createNotificationChannel(
                NotificationChannel(CHANNEL, "KGMusic 下载", NotificationManager.IMPORTANCE_LOW)
            )
            Notification.Builder(this, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val launch = packageManager.getLaunchIntentForPackage(packageName)
        if (launch != null) {
            builder.setContentIntent(
                PendingIntent.getActivity(this, 0, launch, PendingIntent.FLAG_IMMUTABLE)
            )
        }
        val notification = builder.setSmallIcon(R.drawable.ic_stat_kgmusic)
            .setContentTitle("KGMusic 正在下载")
            .setContentText("打开应用查看或暂停任务")
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setProgress(0, 0, true)
            .build()
        startForeground(NOTIFICATION_ID, notification)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int =
        START_NOT_STICKY

    override fun onTimeout(startId: Int, fgsType: Int) {
        // Android's dataSync time budget is not extended by this service.
        // Dart can still proceed while the app is open; tell it this is no
        // longer a background transfer instead of silently promising one.
        onTimeoutReached?.invoke()
        stopSelf()
    }

    internal companion object {
        var onTimeoutReached: (() -> Unit)? = null
        private const val CHANNEL = "com.zephyrixel.kgmusic.downloads"
        private const val NOTIFICATION_ID = 2107
    }
}
