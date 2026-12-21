package com.smartweathertime.smartweathertime

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.media.AudioAttributes
import android.media.Ringtone
import android.media.RingtoneManager
import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import org.json.JSONObject

/**
 * 闹钟响铃界面：可在锁屏上直接显示并点亮屏幕，循环播放系统闹钟铃声并震动。
 * 由 [AlarmRing] 通过全屏 Intent 通知或直接启动；不依赖 Flutter 引擎，应用被杀后仍可响铃。
 */
class AlarmRingActivity : Activity() {
    private var ringtone: Ringtone? = null
    private var vibrator: Vibrator? = null
    private var alarmId: String = ""

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON,
            )
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)

        alarmId = intent.getStringExtra("alarm_id") ?: ""
        val timeText = intent.getStringExtra("time") ?: "--:--"
        val label = intent.getStringExtra("label") ?: ""
        buildUi(timeText, label)
        startRinging()
        AlarmRing.clearNotification(applicationContext)
    }

    private fun dp(v: Int): Int = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v.toFloat(), resources.displayMetrics).toInt()

    private fun buildUi(timeText: String, label: String) {
        val root = FrameLayout(this)
        root.setBackgroundResource(R.drawable.ring_bg)

        val col = LinearLayout(this)
        col.orientation = LinearLayout.VERTICAL
        col.gravity = Gravity.CENTER_HORIZONTAL
        val pad = dp(28)
        col.setPadding(pad, pad, pad, pad)

        fun textView(text: String, sizeSp: Float, color: Int, bold: Boolean, topDp: Int = 0): TextView {
            val tv = TextView(this)
            tv.text = text
            tv.setTextSize(TypedValue.COMPLEX_UNIT_SP, sizeSp)
            tv.setTextColor(color)
            tv.gravity = Gravity.CENTER
            if (bold) tv.setTypeface(Typeface.DEFAULT, Typeface.BOLD)
            val lp = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
            lp.topMargin = dp(topDp)
            tv.layoutParams = lp
            return tv
        }

        col.addView(textView("⏰  晴时闹钟", 15f, 0xFFB9D4F5.toInt(), true))
        col.addView(textView(timeText, 74f, Color.WHITE, true, topDp = 8))
        if (label.isNotBlank()) {
            col.addView(textView(label, 22f, Color.WHITE, true, topDp = 6))
        }
        col.addView(textView("选择「停止」结束响铃，或稍后 5 分钟再次提醒", 13f, 0xFFB9D4F5.toInt(), false, topDp = 14))

        val row = LinearLayout(this)
        row.orientation = LinearLayout.HORIZONTAL
        row.gravity = Gravity.CENTER
        val rowLp = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
        rowLp.topMargin = dp(36)
        row.layoutParams = rowLp

        val snoozeBtn = Button(this)
        snoozeBtn.text = "稍后提醒（5 分钟）"
        snoozeBtn.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
        snoozeBtn.setTextColor(Color.WHITE)
        snoozeBtn.setTypeface(Typeface.DEFAULT, Typeface.BOLD)
        snoozeBtn.setBackgroundResource(R.drawable.btn_secondary)
        snoozeBtn.stateListAnimator = null
        snoozeBtn.setOnClickListener { snooze() }
        val btnLp1 = LinearLayout.LayoutParams(0, dp(54), 1f)
        btnLp1.marginEnd = dp(6)
        row.addView(snoozeBtn, btnLp1)

        val stopBtn = Button(this)
        stopBtn.text = "停止"
        stopBtn.setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
        stopBtn.setTextColor(Color.WHITE)
        stopBtn.setTypeface(Typeface.DEFAULT, Typeface.BOLD)
        stopBtn.setBackgroundResource(R.drawable.btn_primary)
        stopBtn.stateListAnimator = null
        stopBtn.setOnClickListener { stop() }
        val btnLp2 = LinearLayout.LayoutParams(0, dp(54), 1f)
        btnLp2.marginStart = dp(6)
        row.addView(stopBtn, btnLp2)

        col.addView(row)
        root.addView(col, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
        setContentView(root)
    }

    private fun startRinging() {
        try {
            val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            val r = RingtoneManager.getRingtone(applicationContext, uri)
            r.audioAttributes = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            if (Build.VERSION.SDK_INT >= 28) r.isLooping = true
            r.play()
            ringtone = r
        } catch (_: Exception) {
        }
        try {
            val vib: Vibrator? = if (Build.VERSION.SDK_INT >= 31) {
                (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager)?.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            }
            val pattern = longArrayOf(0, 800, 500, 800)
            if (vib != null) {
                if (Build.VERSION.SDK_INT >= 26) {
                    vib.vibrate(VibrationEffect.createWaveform(pattern, 0))
                } else {
                    @Suppress("DEPRECATION")
                    vib.vibrate(pattern, 0)
                }
                vibrator = vib
            }
        } catch (_: Exception) {
        }
    }

    private fun stopRinging() {
        try {
            ringtone?.stop()
        } catch (_: Exception) {
        }
        ringtone = null
        try {
            vibrator?.cancel()
        } catch (_: Exception) {
        }
        vibrator = null
    }

    /** 稍后提醒：5 分钟后再次触发；仅一次的闹钟不恢复主开关，避免次日重复响铃。 */
    private fun snooze() {
        val ctx = applicationContext
        val until = System.currentTimeMillis() + 5 * 60 * 1000L
        val alarm = NativeStore.findAlarm(ctx, alarmId)
        if (alarm != null) {
            val updated = JSONObject(alarm.toString())
            val hasRepeat = (updated.optJSONArray("repeatDays")?.length() ?: 0) > 0
            if (!hasRepeat) updated.put("enabled", false)
            updated.put("snoozeUntil", until)
            NativeStore.updateAlarm(ctx, updated)
        }
        NativeStore.addOp(ctx, JSONObject().put("id", alarmId).put("op", "snooze").put("until", until))
        AlarmScheduler.scheduleAll(ctx)
        finishByUser()
    }

    private fun stop() {
        val ctx = applicationContext
        val alarm = NativeStore.findAlarm(ctx, alarmId)
        if (alarm != null) {
            val updated = JSONObject(alarm.toString())
            val hasRepeat = (updated.optJSONArray("repeatDays")?.length() ?: 0) > 0
            if (!hasRepeat) updated.put("enabled", false)
            updated.put("snoozeUntil", JSONObject.NULL)
            NativeStore.updateAlarm(ctx, updated)
        }
        NativeStore.addOp(ctx, JSONObject().put("id", alarmId).put("op", "stop"))
        AlarmScheduler.scheduleAll(ctx)
        finishByUser()
    }

    private fun finishByUser() {
        stopRinging()
        finish()
    }

    /** 返回键不结束响铃，只把界面退到后台，让铃声继续直到用户明确选择。 */
    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        try {
            moveTaskToBack(true)
        } catch (_: Exception) {
        }
    }

    override fun onDestroy() {
        stopRinging()
        super.onDestroy()
    }
}