// File: app/src/main/java/org/reeloc10/helloworld/MainActivity.kt
// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 reeloc10

package org.reeloc10.helloworld

import android.app.Activity
import android.os.Bundle
import android.widget.TextView

class MainActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)
        findViewById<TextView>(R.id.hello_text).text = "Hello from bwrap!"
    }
}
