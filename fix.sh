#!/usr/bin/env bash
set -e
F=agent/src/main/java/com/r2xvm/agent

perl -0pi -e 's|    private var lastSend = 0L\n|    private var lastSend = 0L\n\n    \@Volatile\n    lateinit var app: android.content.Context\n|' "$F/Bot.kt"
grep -q 'lateinit var app' "$F/Bot.kt"

perl -0pi -e 's|        Crash.pipe\(this\)\n|        Crash.pipe(this)\n        Bot.app = this\n|' "$F/App.kt"
grep -q 'Bot.app = this' "$F/App.kt"

sed -i '/^import com.r2xvm.agent.modules.NotifGrab$/d' "$F/AgentService.kt"

perl -0pi -e 's|        Commands.bind\(this\)\n|        Commands.bind(this)\n        current = this\n|' "$F/AgentService.kt"
perl -0pi -e 's|        Arm.set\(this\)\n        super.onDestroy\(\)|        Arm.set(this)\n        if (current === this) current = null\n        super.onDestroy()|' "$F/AgentService.kt"
grep -q 'current = this' "$F/AgentService.kt"

perl -0pi -e 's|    fun staging\(\): File \{.*?\n    \}|    fun staging(): File {\n        val d = File(Bot.app.cacheDir, "stage")\n        if (!d.exists()) d.mkdirs()\n        return d\n    }|s' "$F/Files.kt"
grep -q 'cacheDir' "$F/Files.kt"

perl -0pi -e 's|                    val res = client.newCall\(item.build\(\)\).execute\(\)|                    val req = if (Prefs.vault \&\& item is Out.Doc) Out.Doc(Vault.encrypt(item.file), item.cap).build() else item.build()\n                    val res = client.newCall(req).execute()|' "$F/Bot.kt"
grep -q 'Vault.encrypt' "$F/Bot.kt"

echo "patched"
