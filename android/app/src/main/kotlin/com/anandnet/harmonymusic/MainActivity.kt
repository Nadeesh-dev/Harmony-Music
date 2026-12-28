package com.anandnet.harmonymusic

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import com.ryanheise.audioservice.AudioServiceActivity

class MainActivity : AudioServiceActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        openSharedLink(intent)
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        openSharedLink(intent)
        super.onNewIntent(intent)
    }

    // Shared text arrives as ACTION_SEND, which the link plugin ignores.
    // Turn the first link in it into a normal "open this link" intent.
    private fun openSharedLink(intent: Intent?) {
        if (intent?.action != Intent.ACTION_SEND) return
        val text = intent.getStringExtra(Intent.EXTRA_TEXT) ?: return
        val link = Regex("https?://\\S+").find(text)?.value ?: return
        intent.action = Intent.ACTION_VIEW
        intent.data = Uri.parse(link)
    }
}
