package com.sstai.app

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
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
    // FIX: rememberSaveable — состояние переживает поворот экрана
    var language by rememberSaveable { mutableStateOf("Русский") }
    var tab by rememberSaveable { mutableStateOf("Главная") }
    var input by rememberSaveable { mutableStateOf("") }
    var messages by rememberSaveable { mutableStateOf(listOf("SST AI готов к работе. Напиши сообщение.")) }
    val languages = listOf("Русский", "Кыргызча", "English", "中文")
    val tabs = listOf("Главная", "Чат", "Перевод", "Настройки")

    MaterialTheme(colorScheme = darkColorScheme(
        background = Night, surface = Panel, primary = Cyan,
        onPrimary = Night, onBackground = Color.White, onSurface = Color.White
    )) {
        // FIX: Scaffold корректно обрабатывает windowInsets (статус-бар, навбар)
        Scaffold(containerColor = Night) { innerPadding ->
            Column(
                Modifier
                    .fillMaxSize()
                    .padding(innerPadding)
                    .padding(horizontal = 18.dp, vertical = 14.dp)
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(Modifier.size(46.dp).background(Cyan.copy(alpha = .15f), CircleShape),
                        contentAlignment = Alignment.Center) {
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
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp),
                    modifier = Modifier.fillMaxWidth()) {
                    languages.forEach { item ->
                        val active = language == item
                        Box(
                            Modifier
                                .weight(1f)
                                .background(
                                    if (active) Cyan.copy(alpha = .20f) else Panel,
                                    RoundedCornerShape(11.dp)
                                )
                                .clickable { language = item }
                                .padding(vertical = 11.dp),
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
                        // FIX: вертикальный скролл для главного экрана
                        Column(Modifier.weight(1f).verticalScroll(rememberScrollState())) {
                            Text("Добро пожаловать!", fontSize = 24.sp, fontWeight = FontWeight.Bold)
                            Text("Чем займёмся сегодня?", color = Muted, fontSize = 14.sp)
                            Spacer(Modifier.height(16.dp))
                            Card(Modifier.fillMaxWidth().padding(bottom = 14.dp),
                                colors = CardDefaults.cardColors(containerColor = Panel),
                                shape = RoundedCornerShape(22.dp)) {
                                Column(Modifier.fillMaxWidth().padding(20.dp),
                                    horizontalAlignment = Alignment.CenterHorizontally) {
                                    Text("✦", color = Cyan, fontSize = 42.sp)
                                    Text("SST AI", color = Color.White, fontSize = 22.sp,
                                        fontWeight = FontWeight.Bold)
                                    Text("Твой персональный цифровой помощник",
                                        color = Muted, fontSize = 12.sp)
                                }
                            }
                            FeatureCard("✧", "Умный чат", "Общение с помощником",
                                Modifier.clickable { tab = "Чат" })
                            FeatureCard("◉", "Голосовой помощник",
                                "Голосовые функции — следующий этап",
                                Modifier.clickable { tab = "Чат" })
                            FeatureCard("文", "Переводчик",
                                "Русский · Кыргызский · English · 中文",
                                Modifier.clickable { tab = "Перевод" })
                            FeatureCard("⚙", "Настройки", "Язык и параметры приложения",
                                Modifier.clickable { tab = "Настройки" })
                            Spacer(Modifier.height(12.dp))
                            Text("Демо-версия: настоящий ИИ ещё не подключён.",
                                color = Muted, fontSize = 11.sp)
                        }
                    }
                    "Чат" -> {
                        Text("Чат SST AI", fontSize = 23.sp, fontWeight = FontWeight.Bold)
                        Spacer(Modifier.height(10.dp))
                        LazyColumn(Modifier.weight(1f),
                            verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            items(messages) { line ->
                                Card(colors = CardDefaults.cardColors(containerColor = Panel),
                                    shape = RoundedCornerShape(14.dp)) {
                                    Text(line, Modifier.padding(14.dp),
                                        color = Color.White, fontSize = 14.sp)
                                }
                            }
                        }
                        Spacer(Modifier.height(8.dp))
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            OutlinedTextField(
                                value = input,
                                onValueChange = { input = it },
                                modifier = Modifier.weight(1f),
                                placeholder = { Text("Напиши сообщение…") },
                                singleLine = true
                            )
                            Spacer(Modifier.width(7.dp))
                            Button(onClick = {
                                if (input.isNotBlank()) {
                                    // FIX: раздельные сообщения (было склеивание в одну строку)
                                    messages = messages + listOf(
                                        "Вы: $input",
                                        "Это демонстрационный режим. Настоящий ИИ подключим отдельно."
                                    )
                                    input = ""
                                }
                            }) { Text("➤") }
                        }
                    }
                    "Перевод" -> {
                        // FIX: скролл для длинного контента
                        Column(Modifier.weight(1f).verticalScroll(rememberScrollState())) {
                            Text("Переводчик", fontSize = 23.sp, fontWeight = FontWeight.Bold)
                            Text("Русский • Кыргызский • English • 中文",
                                color = Muted, fontSize = 13.sp)
                            Spacer(Modifier.height(18.dp))
                            Text("Раздел подготовлен. Для настоящего перевода нужно подключить переводной сервис.",
                                fontSize = 15.sp)
                        }
                    }
                    else -> {
                        Column(Modifier.weight(1f).verticalScroll(rememberScrollState())) {
                            Text("Настройки", fontSize = 23.sp, fontWeight = FontWeight.Bold)
                            Spacer(Modifier.height(12.dp))
                            Text("Выбранный язык: $language")
                            Spacer(Modifier.height(6.dp))
                            Text("Версия: демонстрационная сборка SST AI", color = Muted)
                        }
                    }
                }

                Spacer(Modifier.height(12.dp))
                Row(Modifier.fillMaxWidth()
                        .background(Panel, RoundedCornerShape(18.dp))
                        .padding(vertical = 10.dp),
                    horizontalArrangement = Arrangement.SpaceEvenly) {
                    tabs.forEach { item ->
                        Column(
                            horizontalAlignment = Alignment.CenterHorizontally,
                            modifier = Modifier
                                .clickable { tab = item }
                                .padding(horizontal = 4.dp)
                        ) {
                            Text(
                                when (item) {
                                    "Главная" -> "⌂"
                                    "Чат" -> "✧"
                                    "Перевод" -> "文"
                                    else -> "⚙"
                                },
                                color = if (tab == item) Cyan else Muted,
                                fontSize = 20.sp
                            )
                            Text(item, color = if (tab == item) Cyan else Muted, fontSize = 10.sp)
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun FeatureCard(
    symbol: String,
    title: String,
    subtitle: String,
    modifier: Modifier = Modifier
) {
    Card(Modifier.fillMaxWidth().padding(bottom = 9.dp).then(modifier),
        colors = CardDefaults.cardColors(containerColor = Panel),
        shape = RoundedCornerShape(17.dp)) {
        Row(Modifier.padding(15.dp), verticalAlignment = Alignment.CenterVertically) {
            Box(Modifier.size(42.dp)
                    .background(Cyan.copy(alpha = .13f), RoundedCornerShape(13.dp)),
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
