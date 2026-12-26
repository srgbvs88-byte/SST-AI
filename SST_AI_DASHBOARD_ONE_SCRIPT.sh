#!/usr/bin/env bash
set -euo pipefail

MAIN="app/src/main/java/com/sstai/app/MainActivity.kt"
MANIFEST="app/src/main/AndroidManifest.xml"

if [[ ! -f "$MANIFEST" ]]; then
  echo "ОШИБКА: открой терминал в корне репозитория SST-AI."
  exit 1
fi

mkdir -p "$(dirname "$MAIN")"
if [[ -f "$MAIN" ]]; then
  cp "$MAIN" "$MAIN.backup_$(date +%Y%m%d_%H%M%S)"
fi

cat > "$MAIN" <<'KOTLIN'
package com.sstai.app

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

private val Night = Color(0xFF07111F)
private val Panel = Color(0xFF101F33)
private val Cyan = Color(0xFF45D6E8)
private val Muted = Color(0xFF9FB2C8)

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent { SstAiApp() }
    }
}

@Composable
fun SstAiApp() {
    var language by remember { mutableStateOf("Русский") }
    var tab by remember { mutableStateOf("Главная") }
    var input by remember { mutableStateOf("") }
    var messages by remember { mutableStateOf(listOf("SST AI готов к работе. Напиши сообщение.")) }
    val languages = listOf("Русский", "Кыргызча", "English", "中文")
    val tabs = listOf("Главная", "Чат", "Перевод", "Настройки")

    MaterialTheme(colorScheme = darkColorScheme(
        background = Night, surface = Panel, primary = Cyan,
        onPrimary = Night, onBackground = Color.White, onSurface = Color.White
    )) {
        Surface(Modifier.fillMaxSize(), color = Night) {
            Column(Modifier.fillMaxSize().padding(horizontal = 18.dp, vertical = 14.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(Modifier.size(46.dp).background(Cyan.copy(alpha = .15f), CircleShape), contentAlignment = Alignment.Center) {
                        Text("✦", color = Cyan, fontSize = 27.sp)
                    }
                    Spacer(Modifier.width(12.dp))
                    Column(Modifier.weight(1f)) {
                        Text("SST AI", fontSize = 25.sp, fontWeight = FontWeight.Bold)
                        Text("ТВОЙ УМНЫЙ ПОМОЩНИК", fontSize = 10.sp, color = Muted, letterSpacing = 1.5.sp)
                    }
                    Text("● ONLINE", color = Cyan, fontSize = 11.sp, fontWeight = FontWeight.Bold)
                }
                Spacer(Modifier.height(18.dp))
                Text("Язык интерфейса", color = Muted, fontSize = 12.sp)
                Spacer(Modifier.height(7.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp), modifier = Modifier.fillMaxWidth()) {
                    languages.forEach { item ->
                        val active = language == item
                        Box(
                            Modifier.weight(1f).background(if (active) Cyan.copy(alpha = .20f) else Panel, RoundedCornerShape(11.dp))
                                .clickable { language = item }.padding(vertical = 11.dp),
                            contentAlignment = Alignment.Center
                        ) {
                            Text(item, color = if (active) Cyan else Muted, fontSize = 10.sp,
                                fontWeight = if (active) FontWeight.Bold else FontWeight.Normal)
                        }
                    }
                }
                Spacer(Modifier.height(20.dp))

                when (tab) {
                    "Главная" -> {
                        Text("Добро пожаловать!", fontSize = 24.sp, fontWeight = FontWeight.Bold)
                        Text("Чем займёмся сегодня?", color = Muted, fontSize = 14.sp)
                        Spacer(Modifier.height(16.dp))
                        Card(Modifier.fillMaxWidth().padding(bottom = 14.dp),
                            colors = CardDefaults.cardColors(containerColor = Panel), shape = RoundedCornerShape(22.dp)) {
                            Column(Modifier.fillMaxWidth().padding(20.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                                Text("✦", color = Cyan, fontSize = 42.sp)
                                Text("SST AI", color = Color.White, fontSize = 22.sp, fontWeight = FontWeight.Bold)
                                Text("Твой персональный цифровой помощник", color = Muted, fontSize = 12.sp)
                            }
                        }
                        FeatureCard("✧", "Умный чат", "Общение с помощником", Modifier.clickable { tab = "Чат" })
                        FeatureCard("◉", "Голосовой помощник", "Голосовые функции — следующий этап", Modifier.clickable { tab = "Чат" })
                        FeatureCard("文", "Переводчик", "Русский · Кыргызский · English · 中文", Modifier.clickable { tab = "Перевод" })
                        FeatureCard("⚙", "Настройки", "Язык и параметры приложения", Modifier.clickable { tab = "Настройки" })
                        Spacer(Modifier.weight(1f))
                        Text("Демо-версия: настоящий ИИ ещё не подключён.", color = Muted, fontSize = 11.sp)
                    }
                    "Чат" -> {
                        Text("Чат SST AI", fontSize = 23.sp, fontWeight = FontWeight.Bold)
                        Spacer(Modifier.height(10.dp))
                        LazyColumn(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            items(messages) { line ->
                                Card(colors = CardDefaults.cardColors(containerColor = Panel), shape = RoundedCornerShape(14.dp)) {
                                    Text(line, Modifier.padding(14.dp), color = Color.White, fontSize = 14.sp)
                                }
                            }
                        }
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            OutlinedTextField(input, { input = it }, Modifier.weight(1f),
                                placeholder = { Text("Напиши сообщение…") }, singleLine = true)
                            Spacer(Modifier.width(7.dp))
                            Button(onClick = {
                                if (input.isNotBlank()) {
                                    messages = messages + "Вы: $input" + "Это демонстрационный режим. Настоящий ИИ подключим отдельно."
                                    input = ""
                                }
                            }) { Text("➤") }
                        }
                    }
                    "Перевод" -> {
                        Text("Переводчик", fontSize = 23.sp, fontWeight = FontWeight.Bold)
                        Text("Русский • Кыргызский • English • 中文", color = Muted, fontSize = 13.sp)
                        Spacer(Modifier.height(18.dp))
                        Text("Раздел подготовлен. Для настоящего перевода нужно подключить переводной сервис.", fontSize = 15.sp)
                    }
                    else -> {
                        Text("Настройки", fontSize = 23.sp, fontWeight = FontWeight.Bold)
                        Spacer(Modifier.height(12.dp))
                        Text("Выбранный язык: $language")
                        Text("Версия: демонстрационная сборка SST AI", color = Muted)
                    }
                }

                if (tab != "Главная" && tab != "Чат") Spacer(Modifier.weight(1f))
                Spacer(Modifier.height(12.dp))
                Row(Modifier.fillMaxWidth().background(Panel, RoundedCornerShape(18.dp)).padding(vertical = 10.dp),
                    horizontalArrangement = Arrangement.SpaceEvenly) {
                    tabs.forEach { item ->
                        Column(horizontalAlignment = Alignment.CenterHorizontally,
                            modifier = Modifier.clickable { tab = item }.padding(horizontal = 4.dp)) {
                            Text(when (item) { "Главная" -> "⌂"; "Чат" -> "✧"; "Перевод" -> "文"; else -> "⚙" },
                                color = if (tab == item) Cyan else Muted, fontSize = 20.sp)
                            Text(item, color = if (tab == item) Cyan else Muted, fontSize = 10.sp)
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun FeatureCard(symbol: String, title: String, subtitle: String, modifier: Modifier = Modifier) {
    Card(Modifier.fillMaxWidth().padding(bottom = 9.dp).then(modifier),
        colors = CardDefaults.cardColors(containerColor = Panel), shape = RoundedCornerShape(17.dp)) {
        Row(Modifier.padding(15.dp), verticalAlignment = Alignment.CenterVertically) {
            Box(Modifier.size(42.dp).background(Cyan.copy(alpha = .13f), RoundedCornerShape(13.dp)),
                contentAlignment = Alignment.Center) {
                Text(symbol, color = Cyan, fontSize = 21.sp)
            }
            Spacer(Modifier.width(12.dp))
            Column {
                Text(title, color = Color.White, fontWeight = FontWeight.SemiBold, fontSize = 15.sp)
                Text(subtitle, color = Muted, fontSize = 11.sp)
            }
        }
    }
}
KOTLIN

echo "Экран обновлён. Проверяю сборку..."
if [[ -x "./gradlew" ]]; then
  ./gradlew assembleDebug
else
  echo "Gradle wrapper не найден — сборку выполнит GitHub Actions."
fi

git add "$MAIN"
if ! git diff --cached --quiet; then
  git commit -m "Update SST AI dashboard with four languages"
  git push origin main
else
  echo "Нет новых изменений для отправки."
fi

echo
echo "ГОТОВО. Открой GitHub → Actions и дождись зелёной галочки."
echo "Затем скачай APK из Artifacts."
