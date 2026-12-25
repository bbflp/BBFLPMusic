# BBFLP Music

Локальный SwiftUI-плеер, рассчитанный на iOS 15+.

## Что включено
- Локальная библиотека и копирование импортируемых аудиофайлов в Documents/Music.
- Чтение общих метаданных и встроенной обложки через AVURLAsset.
- Ручная обложка через системный UIImagePickerController (работает с iOS 15).
- Воспроизведение через AVAudioPlayer, перемотка, громкость, shuffle, repeat.
- Фоновая аудиосессия и команды экрана блокировки / Control Center.
- Поиск, сортировка, удаление и локальные плейлисты.
- Mini player и полноэкранный экран Now Playing.

## Создание Xcode-проекта
1. Xcode → File → New → Project → iOS → App.
2. Product Name: `BBFLPMusic`; Interface: SwiftUI; Language: Swift.
3. Deployment Target: iOS 15.0; Devices: iPhone.
4. Удалите созданный `ContentView.swift` (или оставьте, но не подключайте).
5. Перетащите папки `Models`, `Managers`, `Views`, `Utilities` и `BBFLPMusicApp.swift` в Project Navigator. Отметьте Copy items if needed и Add to target.
6. В Build Settings задайте `Info.plist` как файл из папки Resources (Generate Info.plist File = No), либо вручную добавьте ключи из `Resources/Info.plist` в Target → Info.
7. В Signing & Capabilities добавьте Background Modes → Audio, если ключ UIBackgroundModes не подхватился.
8. Соберите на реальном iPhone.

## Ограничения / честные оговорки
- AVAudioPlayer не является универсальным FLAC-декодером. FLAC можно импортировать, но воспроизведение зависит от того, распознаёт ли его системный AVFoundation на конкретной версии iOS. Гарантированная поддержка FLAC потребует встроенного декодера, что противоречит требованию «только системные фреймворки».
- Файловый пикер показывает аудиофайлы, которые предоставляет Files. Для FLAC можно выбрать «Обзор» и проверить файл вручную, если провайдер не отфильтровывает его по UTType.
- Share Extension в этот минимальный проект не включена: это отдельный target с App Group или копированием через extension context. Сейчас работает Open In / onOpenURL. Для передачи через Share Sheet нужно добавить Share Extension target.
- Доминирующий цвет вычисляется не в этой сборке; системный accent остаётся адаптивным. Визуальный фон Now Playing размывается из текущей обложки.
- Прогресс и текущая позиция обновляются во время проигрывания. Сохранение позиции между перезапусками и восстановление очереди можно добавить следующим этапом.

## Сборка IPA для sideload
Неподписанный IPA не устанавливается на iPhone. AltStore/Sideloadly подписывают приложение сертификатом Apple ID при установке.

Практический путь:
1. Xcode → Product → Archive.
2. Organizer → Distribute App → Development / Ad Hoc (вариант зависит от способа установки и профиля).
3. Экспортируйте IPA и импортируйте его в AltStore/Sideloadly.
4. Если нужен именно unsigned payload для последующей подписи сторонней утилитой: экспортируйте .app, создайте папку `Payload`, положите туда `BBFLPMusic.app`, затем заархивируйте именно папку Payload и переименуйте `.zip` в `.ipa`. Такой файл всё равно должен быть подписан перед установкой.

Можно также собрать архив командой `xcodebuild archive`, но экспорт и подпись зависят от provisioning profile и сертификата.

## Безопасность данных
Музыка и обложки хранятся только в Documents/Music и Documents/Covers. Сетевых вызовов и сторонних SDK нет.
