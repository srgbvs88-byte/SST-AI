#!/usr/bin/env bash
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$ROOT"

if [[ ! -f "settings.gradle.kts" || ! -d "app/src/main" ]]; then
  echo "ОШИБКА: запусти скрипт из корня репозитория SST-AI."
  exit 1
fi

MAIN="app/src/main/java/com/sstai/app/MainActivity.kt"
mkdir -p "$(dirname "$MAIN")" ".github/workflows"

if [[ -f "$MAIN" ]]; then
  cp "$MAIN" "${MAIN}.backup"
  echo "Старая версия сохранена: ${MAIN}.backup"
fi

cat > "$MAIN" <<'KOTLIN'
package com.sstai.app

import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.speech.RecognizerIntent
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import org.json.JSONArray
import org.json.JSONObject
import java.util.Locale

private val Background = Color(0xFF081321)
private val Panel = Color(0xFF12243A)
private val Accent = Color(0xFF54C8FF)
private val Muted = Color(0xFF9DB2C8)

data class ChatMessage(val text: String, val fromUser: Boolean)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            MaterialTheme {
                SSTAIApp()
            }
        }
    }
}

@Composable
private fun SSTAIApp() {
    val context = LocalContext.current
    val messages = remember {
        mutableStateListOf<ChatMessage>().apply {
            addAll(loadHistory(context))
            if (isEmpty()) add(
                ChatMessage(
                    "Здравствуйте! Я SST AI. Сейчас работаю в бесплатном локальном режиме. " +
                        "Могу отвечать на несколько простых команд, а полноценную ИИ-модель подключим отдельно.",
                    false
                )
            )
        }
    }
    var input by rememberSaveable { mutableStateOf("") }
    var voiceNotice by remember { mutableStateOf("") }

    val voiceLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.StartActivityForResult()
    ) { result ->
        val spoken = result.data
            ?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)
            ?.firstOrNull()
        if (!spoken.isNullOrBlank()) input = spoken
    }

    fun startVoiceInput() {
        try {
            val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(
                    RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                    RecognizerIntent.LANGUAGE_MODEL_FREE_FORM
                )
                putExtra(RecognizerIntent.EXTRA_LANGUAGE, "ru-RU")
                putExtra(RecognizerIntent.EXTRA_PROMPT, "Скажите сообщение для SST AI")
            }
            voiceLauncher.launch(intent)
            voiceNotice = ""
        } catch (_: Exception) {
            voiceNotice = "Голосовой ввод недоступен на этом устройстве."
        }
    }

    fun sendMessage() {
        val question = input.trim()
        if (question.isEmpty()) return
        messages.add(ChatMessage(question, true))
        input = ""
        messages.add(ChatMessage(localReply(question), false))
        saveHistory(context, messages)
    }

    Surface(
        modifier = Modifier.fillMaxSize(),
        color = Background
    ) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(horizontal = 16.dp, vertical = 14.dp)
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Surface(
                    modifier = Modifier.size(44.dp),
                    color = Color(0xFF173D60),
                    shape = RoundedCornerShape(14.dp)
                ) {
                    androidx.compose.foundation.layout.Box(
                        contentAlignment = Alignment.Center
                    ) {
                        Text("AI", color = Accent, fontWeight = FontWeight.Bold, fontSize = 19.sp)
                    }
                }
                Column(modifier = Modifier.padding(start = 12.dp)) {
                    Text("SST AI", color = Color.White, fontSize = 22.sp, fontWeight = FontWeight.Bold)
                    Text("PERSONAL ASSISTANT · БЕСПЛАТНЫЙ РЕЖИМ", color = Muted, fontSize = 9.sp)
                }
            }

            Spacer(Modifier.height(14.dp))
            Text(
                "Локальный чат",
                color = Accent,
                fontSize = 14.sp,
                fontWeight = FontWeight.SemiBold
            )
            Text(
                "Ответы формируются на телефоне. Интернет и платный API не используются.",
                color = Muted,
                fontSize = 11.sp
            )
            Spacer(Modifier.height(12.dp))

            LazyColumn(
                modifier = Modifier
                    .weight(1f)
                    .fillMaxWidth(),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                items(messages) { message ->
                    MessageBubble(message)
                }
            }

            if (voiceNotice.isNotBlank()) {
                Text(voiceNotice, color = Muted, fontSize = 11.sp)
            }

            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically
            ) {
                OutlinedTextField(
                    value = input,
                    onValueChange = { input = it },
                    modifier = Modifier.weight(1f),
                    placeholder = { Text("Напишите сообщение…", color = Muted) },
                    singleLine = true,
                    keyboardOptions = KeyboardOptions(imeAction = ImeAction.Send),
                    keyboardActions = KeyboardActions(onSend = { sendMessage() })
                )
                TextButton(onClick = { startVoiceInput() }) {
                    Text("🎙", fontSize = 20.sp)
                }
            }
            Spacer(Modifier.height(6.dp))
            Button(
                onClick = { sendMessage() },
                modifier = Modifier.fillMaxWidth(),
                colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF176A9B))
            ) {
                Text("Отправить")
            }
            TextButton(
                onClick = {
                    messages.clear()
                    messages.add(ChatMessage("История очищена. Чем могу помочь?", false))
                    saveHistory(context, messages)
                },
                modifier = Modifier.align(Alignment.End)
            ) {
                Text("Очистить историю", color = Muted, fontSize = 11.sp)
            }
        }
    }
}

@Composable
private fun MessageBubble(message: ChatMessage) {
    Column(
        modifier = Modifier.fillMaxWidth(),
        horizontalAlignment = if (message.fromUser) Alignment.End else Alignment.Start
    ) {
        Surface(
            color = if (message.fromUser) Color(0xFF174C70) else Panel,
            shape = RoundedCornerShape(16.dp)
        ) {
            Text(
                text = message.text,
                modifier = Modifier.padding(horizontal = 14.dp, vertical = 10.dp),
                color = Color.White,
                fontSize = 14.sp
            )
        }
    }
}

private fun localReply(question: String): String {
    val q = question.lowercase(Locale.ROOT)
    return when {
        listOf("привет", "здравств", "салам", "саламат").any { q.contains(it) } ->
            "Здравствуйте! Чем могу помочь? Сейчас я работаю в локальном режиме."
        q.contains("время") || q.contains("час") ->
            "Я пока не подключён к системным данным времени. Могу помочь с текстом, переводом или простыми командами."
        q.contains("перев") || q.contains("англий") || q.contains("кыргыз") || q.contains("русск") ->
            "Напишите фразу и укажите, на какой язык её перевести. В этой бесплатной версии перевод ограничен встроенными примерами."
        q.contains("помощ") || q == "что ты умеешь" ->
            "Сейчас доступны простой диалог, сохранение истории и голосовой ввод через службу распознавания речи телефона. Полноценная ИИ-модель пока не подключена."
        q.contains("как дела") ->
            "Я готов помочь. Пока это демонстрационный локальный режим SST AI."
        else ->
            "Я получил сообщение: «$question».\n\nПока у меня нет подключённой ИИ-модели, поэтому я не могу дать полноценный интеллектуальный ответ. Но чат, история и ввод текста уже работают."
    }
}

private fun saveHistory(context: Context, messages: List<ChatMessage>) {
    val array = JSONArray()
    messages.takeLast(100).forEach { message ->
        array.put(
            JSONObject()
                .put("text", message.text)
                .put("user", message.fromUser)
        )
    }
    context.getSharedPreferences("sst_ai_chat", Context.MODE_PRIVATE)
        .edit()
        .putString("history", array.toString())
        .apply()
}

private fun loadHistory(context: Context): List<ChatMessage> {
    return try {
        val raw = context.getSharedPreferences("sst_ai_chat", Context.MODE_PRIVATE)
            .getString("history", null) ?: return emptyList()
        val array = JSONArray(raw)
        buildList {
            for (i in 0 until array.length()) {
                val item = array.getJSONObject(i)
                add(
                    ChatMessage(
                        item.optString("text"),
                        item.optBoolean("user")
                    )
                )
            }
        }
    } catch (_: Exception) {
        emptyList()
    }
}
KOTLIN

cat > .github/workflows/build-apk.yml <<'YAML'
name: Build SST AI APK

on:
  workflow_dispatch:
  push:
    branches: [main]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: '17'
      - uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: '8.11.1'
      - name: Build debug APK
        run: gradle assembleDebug
      - uses: actions/upload-artifact@v4
        with:
          name: SST-AI-APK
          path: app/build/outputs/apk/debug/*.apk
YAML

echo
echo "Готово: обновлены экран чата и workflow сборки."
echo "Важно: это бесплатный локальный демонстрационный чат, не подключённая ИИ-модель."
echo "Проверь изменения командой: git status --short"
