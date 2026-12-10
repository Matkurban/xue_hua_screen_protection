package com.kurban.xue_hua_screen_protection.overlay

import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import com.kurban.xue_hua_screen_protection.ScreenProtectionMaskStyleMessage
import com.kurban.xue_hua_screen_protection.config.MaskOverlayConfig

internal class PrivacyOverlayViewFactory {
    fun build(context: Context, config: MaskOverlayConfig, viewTag: String): View {
        val container = FrameLayout(context).apply {
            tag = viewTag
            isClickable = true
            isFocusable = true
            val alphaAdjustedBg =
                if (config.style == ScreenProtectionMaskStyleMessage.BLUR &&
                    Build.VERSION.SDK_INT >= Build.VERSION_CODES.S
                ) {
                    Color.argb(
                        195,
                        Color.red(config.backgroundColor),
                        Color.green(config.backgroundColor),
                        Color.blue(config.backgroundColor)
                    )
                } else {
                    config.backgroundColor
                }
            setBackgroundColor(alphaAdjustedBg)
        }

        val column = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            val pad = dpToPx(context, 32f)
            setPadding(pad, pad, pad, pad)
        }

        if (config.showLockIcon) {
            val badgeSize = dpToPx(context, 64f)
            val badge = TextView(context).apply {
                text = "🔒"
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 26f)
                gravity = Gravity.CENTER
                background = GradientDrawable().apply {
                    shape = GradientDrawable.OVAL
                    setColor(Color.argb(38, 255, 255, 255))
                }
                layoutParams = LinearLayout.LayoutParams(badgeSize, badgeSize).apply {
                    bottomMargin = dpToPx(context, 16f)
                }
            }
            column.addView(badge)
        }

        if (config.title.isNotEmpty()) {
            val titleView = TextView(context).apply {
                text = config.title
                setTextColor(config.textColor)
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 20f)
                typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
                gravity = Gravity.CENTER
                layoutParams = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.WRAP_CONTENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT
                ).apply {
                    bottomMargin = dpToPx(context, 8f)
                }
            }
            column.addView(titleView)
        }

        if (config.subtitle.isNotEmpty()) {
            val subtitleView = TextView(context).apply {
                text = config.subtitle
                setTextColor(
                    Color.argb(
                        210,
                        Color.red(config.textColor),
                        Color.green(config.textColor),
                        Color.blue(config.textColor)
                    )
                )
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
                gravity = Gravity.CENTER
            }
            column.addView(subtitleView)
        }

        container.addView(
            column,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
                Gravity.CENTER
            )
        )
        return container
    }

    private fun dpToPx(context: Context, dp: Float): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            dp,
            context.resources.displayMetrics
        ).toInt()
    }
}
