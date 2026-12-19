package com.zephyrixel.kgmusic

import android.app.Activity
import android.content.res.Configuration
import android.os.Build
import android.view.View
import android.view.WindowInsets
import android.view.WindowInsetsController
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Owns only the top system bar, while the current Flutter player requests it. */
internal class PlayerStatusBar(private val activity: Activity) {
    private var channel: MethodChannel? = null
    private var owner: Int? = null
    private var foreground = false
    private var restore: (() -> Unit)? = null

    fun attach(engine: FlutterEngine) {
        channel = MethodChannel(engine.dartExecutor.binaryMessenger, "kgmusic/player_status_bar").also {
            it.setMethodCallHandler { call, result ->
                if (call.method != "setHidden") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val args = call.arguments as? List<*>
                val sender = args?.getOrNull(0) as? Int
                val hidden = args?.getOrNull(1) as? Boolean
                if (sender == null || hidden == null) {
                    result.error("invalid_argument", "Expected a player owner and visibility", null)
                    return@setMethodCallHandler
                }
                if (hidden) owner = sender
                else if (owner == sender) owner = null
                update()
                result.success(null)
            }
        }
    }

    fun setForeground(value: Boolean) {
        foreground = value
        update()
    }

    fun update() {
        val hide = owner != null && foreground && !activity.isInMultiWindowMode &&
            activity.resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
        if (hide) {
            // A transient reveal by the user's edge gesture is not a reason to hide again.
            if (restore == null) restore = hideTopBar()
        } else {
            restore?.invoke()
            restore = null
        }
    }

    fun detach() {
        owner = null
        update()
        channel?.setMethodCallHandler(null)
        channel = null
    }

    @Suppress("DEPRECATION")
    private fun hideTopBar(): (() -> Unit)? {
        val window = activity.window
        val decor = window.decorView
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val controller = window.insetsController ?: return null
            val behavior = controller.systemBarsBehavior
            val top = WindowInsets.Type.statusBars()
            val wasVisible = decor.rootWindowInsets?.isVisible(top) != false
            controller.systemBarsBehavior = WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            controller.hide(top)
            return {
                controller.systemBarsBehavior = behavior
                if (wasVisible) controller.show(top) else controller.hide(top)
            }
        }

        val mask = View.SYSTEM_UI_FLAG_FULLSCREEN or View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
        val previous = decor.systemUiVisibility and mask
        decor.systemUiVisibility = decor.systemUiVisibility or mask
        // Preserve colors, layout and navigation flags changed during playback.
        return { decor.systemUiVisibility = (decor.systemUiVisibility and mask.inv()) or previous }
    }
}
