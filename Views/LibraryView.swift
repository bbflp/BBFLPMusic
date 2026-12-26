import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct LibraryView: View {
    @EnvironmentObject var library: LibraryStore
    @EnvironmentObject var player: AudioPlayerManager
    @State private var search = ""
    @State private var editingTrack: Track?
    @AppStorage("librarySort") private var sort = 0
    @AppStorage("libraryGroup") private var group = 0
    @AppStorage("libraryRecent") private var recentOnly = false
    @State private var selectedGroup: String? = nil

    private func groupName(_ track: Track) -> String {
        let value = group == 1 ? track.artist : group == 2 ? track.album : (track.genre ?? "")
        return value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Не указано" : value
    }

    private var groupNames: [String] {
        Array(Set(library.tracks.map(groupName))).sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }
    @State private var showImporter = false
    @State private var pending = 0
    @State private var errors: [String] = []
    @State private var showResult = false
    @State private var imported = 0
    @State private var pickerDismissed = true
    @State private var deleteCandidate: Track? = nil
    @State private var confirmDelete = false
    @State private var selectionMode = false
    @State private var selectedIDs = Set<UUID>()
    @State private var favoritesOnly = false

    var visible: [Track] {
        let filtered = library.tracks.filter {
            (!favoritesOnly || $0.favorite) &&
            (!recentOnly || $0.dateAdded >= Date().addingTimeInterval(-7 * 86400)) &&
            (group == 0 || selectedGroup == nil || groupName($0) == selectedGroup) &&
            (search.isEmpty || $0.title.localizedCaseInsensitiveContains(search) ||
             $0.artist.localizedCaseInsensitiveContains(search) ||
             $0.album.localizedCaseInsensitiveContains(search) || ($0.genre ?? "").localizedCaseInsensitiveContains(search) || ($0.year ?? "").localizedCaseInsensitiveContains(search) || $0.fileName.localizedCaseInsensitiveContains(search))
        }
        switch sort {
        case 1: return filtered.sorted { $0.artist.localizedCaseInsensitiveCompare($1.artist) == .orderedAscending }
        case 2: return filtered.sorted { $0.dateAdded > $1.dateAdded }
        case 3: return filtered.sorted { $0.duration > $1.duration }
        case 4: return filtered.sorted { $0.album.localizedCaseInsensitiveCompare($1.album) == .orderedAscending }
        case 5: return filtered.sorted { $0.dateAdded < $1.dateAdded }
        default: return filtered.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 10) {
                HStack {
                    Text(favoritesOnly ? "Избранное" : "Моя музыка").font(.largeTitle.bold())
                    Spacer()
                    Button { selectionMode.toggle(); selectedIDs.removeAll() } label: {
                        Image(systemName: selectionMode ? "xmark" : "checklist")
                            .font(.title3.bold()).padding(10).background(.ultraThinMaterial, in: Circle())
                    }
                    Button { favoritesOnly.toggle() } label: {
                        Image(systemName: favoritesOnly ? "heart.fill" : "heart")
                            .font(.title3.bold()).padding(10).background(.ultraThinMaterial, in: Circle())
                    }.foregroundColor(favoritesOnly ? .pink : .primary)
                    Button { pickerDismissed = false; showImporter = true } label: {
                        Image(systemName: "plus").font(.title3.bold()).padding(10)
                            .background(.ultraThinMaterial, in: Circle())
                    }.disabled(pending > 0)
                }.padding(.horizontal)

                if pending > 0 { ProgressView("Импорт: осталось \(pending)") }
                HStack {
                    Image(systemName: "magnifyingglass").foregroundColor(.secondary)
                    TextField("Поиск музыки", text: $search)
                    Menu {
                        Button("По названию") { sort = 0 }
                        Button("По исполнителю") { sort = 1 }
                        Button("Сначала новые") { sort = 2 }
                        Button("По длительности") { sort = 3 }
                        Button("По альбому") { sort = 4 }
                        Button("Сначала старые") { sort = 5 }
                    } label: { Image(systemName: "arrow.up.arrow.down").padding(8) }
                }
                .padding(12).background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
                .padding(.horizontal)

                VStack(spacing: 8) {
                    Picker("Раздел", selection: $group) {
                        Text("Треки").tag(0)
                        Text("Артисты").tag(1)
                        Text("Альбомы").tag(2)
                        Text("Жанры").tag(3)
                    }.pickerStyle(.segmented)
                    .onChange(of: group) { _ in selectedGroup = nil }
                    HStack {
                        if group != 0 {
                            Menu {
                                Button("Все") { selectedGroup = nil }
                                ForEach(groupNames, id: \.self) { name in
                                    Button(name) { selectedGroup = name }
                                }
                            } label: {
                                Label(selectedGroup ?? "Все", systemImage: "line.3.horizontal.decrease.circle")
                                    .lineLimit(1)
                            }
                        }
                        Spacer()
                        Button { recentOnly.toggle() } label: {
                            Label("Новые", systemImage: recentOnly ? "clock.fill" : "clock")
                                .foregroundColor(recentOnly ? .accentColor : .secondary)
                        }
                    }.font(.subheadline)
                    HStack {
                        Text("Треков: \(visible.count)")
                        Spacer()
                        Text(timeString(visible.reduce(0) { $0 + $1.duration }))
                    }.font(.caption).foregroundColor(.secondary)
                }.padding(.horizontal)
                List {
                    if visible.isEmpty {
                        Text("Нет подходящих треков").foregroundColor(.secondary)
                    }
                    ForEach(visible) { track in
                        HStack(spacing: 8) {
                            if selectionMode {
                                Button {
                                    if selectedIDs.contains(track.id) { selectedIDs.remove(track.id) }
                                    else { selectedIDs.insert(track.id) }
                                } label: {
                                    Image(systemName: selectedIDs.contains(track.id) ? "checkmark.circle.fill" : "circle")
                                        .font(.title2).foregroundColor(selectedIDs.contains(track.id) ? .accentColor : .secondary)
                                }.buttonStyle(.plain)
                            }
                            Button { player.play(track, queue: visible) } label: {
                                TrackRow(track: track).contentShape(Rectangle())
                            }.buttonStyle(.plain)
                            if track.favorite {
                                Image(systemName: "heart.fill").font(.caption).foregroundColor(.pink)
                            }
                            Menu {
                                Button { editingTrack = track } label: { Label("Редактировать", systemImage: "pencil") }
                                Button { player.playNext(track) } label: { Label("Следующим", systemImage: "text.line.first.and.arrowtriangle.forward") }
                                Button { player.addToQueue(track) } label: { Label("В конец очереди", systemImage: "text.append") }
                                Button { library.toggleFavorite(track) } label: {
                                    Label(track.favorite ? "Убрать из избранного" : "В избранное",
                                          systemImage: track.favorite ? "heart.slash" : "heart")
                                }
                                if !library.playlists.isEmpty {
                                    Menu("Добавить в плейлист") {
                                        ForEach(library.playlists) { playlist in
                                            Button(playlist.name) { library.add(track, to: playlist.id) }
                                        }
                                    }
                                }
                                Button(role: .destructive) {
                                    deleteCandidate = track
                                    confirmDelete = true
                                } label: { Label("Удалить трек", systemImage: "trash") }
                            } label: {
                                Image(systemName: "ellipsis").frame(width: 40, height: 44).contentShape(Rectangle())
                            }.buttonStyle(.borderless)
                        }
                        .listRowBackground(Color.clear)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button { player.playNext(track) } label: { Label("Следующим", systemImage: "text.line.first.and.arrowtriangle.forward") }.tint(.blue)
                            Button(role: .destructive) {
                                deleteCandidate = track
                                confirmDelete = true
                            } label: { Label("Удалить", systemImage: "trash") }
                        }
                    }
                    .onDelete { offsets in
                        let snapshot = visible
                        for index in offsets { player.clearIfCurrent(snapshot[index]) }
                        library.delete(at: offsets, from: snapshot)
                    }
                }
                .listStyle(.plain)

                if selectionMode {
                    HStack {
                        Text("Выбрано: \(selectedIDs.count)").font(.subheadline.weight(.semibold))
                        Spacer()
                        Button("В очередь") { library.tracks.filter { selectedIDs.contains($0.id) }.forEach(player.addToQueue); selectedIDs.removeAll(); selectionMode = false }
                            .disabled(selectedIDs.isEmpty)
                        Button("В избранное") { library.tracks.filter { selectedIDs.contains($0.id) && !$0.favorite }.forEach(library.toggleFavorite); selectedIDs.removeAll(); selectionMode = false }
                            .disabled(selectedIDs.isEmpty)
                        Button(role: .destructive) { confirmBulkDelete = true } label: { Image(systemName: "trash") }
                            .disabled(selectedIDs.isEmpty)
                    }.padding(.horizontal, 16).padding(.vertical, 10).background(.ultraThinMaterial)
                }
            }
            .padding(.top, 10)
            .navigationBarHidden(true)
            .sheet(item: $editingTrack) { track in
                TrackEditorView(draft: track).environmentObject(library)
            }
            .sheet(isPresented: $showImporter, onDismiss: { pickerDismissed = true; if pending == 0 && imported + errors.count > 0 { showResult = true } }) {
                MusicDocumentPicker { urls in
                    showImporter = false
                    guard !urls.isEmpty else { return }
                    pending = urls.count
                    imported = 0
                    errors = []
                    for url in urls {
                        ImportCoordinator.shared.importURL(url, into: library) { error in
                            if let error = error { errors.append(error) } else { imported += 1 }
                            pending -= 1
                            if pending == 0 && pickerDismissed { showResult = true }
                        }
                    }
                }
            }
            .confirmationDialog("Удалить трек?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Удалить", role: .destructive) {
                    if let track = deleteCandidate {
                        player.clearIfCurrent(track)
                        library.deleteTracks([track.id])
                    }
                    deleteCandidate = nil
                }
                Button("Отмена", role: .cancel) { deleteCandidate = nil }
            } message: { Text(deleteCandidate?.title ?? "") }
            .confirmationDialog("Удалить выбранные треки?", isPresented: $confirmBulkDelete, titleVisibility: .visible) {
                Button("Удалить \(selectedIDs.count)", role: .destructive) {
                    for track in library.tracks where selectedIDs.contains(track.id) { player.clearIfCurrent(track) }
                    library.deleteTracks(Array(selectedIDs))
                    selectedIDs.removeAll()
                    selectionMode = false
                }
                Button("Отмена", role: .cancel) {}
            }
            .alert("Результат импорта", isPresented: $showResult) {
                Button("OK", role: .cancel) { imported = 0; errors = [] }
            } message: {
                Text("Добавлено: \(imported)\n" + errors.joined(separator: "\n"))
            }
        }
    }

    @State private var confirmBulkDelete = false
}

struct TrackRow: View {
    let track: Track
    @AppStorage("appearanceRows") private var rows = 1
    @AppStorage("appearanceCovers") private var covers = true
    var body: some View {
        HStack(spacing: 12) {
            if covers { ArtworkView(track: track, size: rows == 0 ? 36 : rows == 2 ? 68 : 54) }
            VStack(alignment: .leading, spacing: 4) {
                Text(track.title).font(.system(.body, design: .rounded).weight(.semibold)).lineLimit(1)
                Text(track.artist).font(.caption).foregroundColor(.secondary).lineLimit(1)
            }
            Spacer()
            Text(timeString(track.duration)).font(.caption2.monospacedDigit()).foregroundColor(.secondary)
        }.padding(.vertical, rows == 0 ? 1 : rows == 2 ? 10 : 4)
    }
}

func timeString(_ seconds: TimeInterval) -> String {
    guard seconds.isFinite else { return "0:00" }
    return String(format: "%d:%02d", Int(seconds) / 60, Int(seconds) % 60)
}

struct MusicDocumentPicker: UIViewControllerRepresentable {
    let onPick: ([URL]) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.audio, .mp3, .mpeg4Audio, .wav, .mpeg4Movie], asCopy: true)
        picker.allowsMultipleSelection = true
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPick: ([URL]) -> Void
        init(onPick: @escaping ([URL]) -> Void) { self.onPick = onPick }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) { onPick(urls) }
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { onPick([]) }
    }
}


struct TrackEditorView: View {
    @EnvironmentObject private var library: LibraryStore
    @Environment(\.dismiss) private var dismiss
    @State var draft: Track
    @State private var image: UIImage?
    @State private var pickPhoto = false
    @State private var removeCover = false

    var body: some View {
        NavigationView {
            Form {
                Section("Обложка") {
                    HStack {
                        Spacer()
                        if let image = image {
                            Image(uiImage: image).resizable().scaledToFit().frame(width: 140, height: 140)
                        } else if !removeCover {
                            ArtworkView(track: draft, size: 140)
                        } else {
                            Image(systemName: "music.note").font(.largeTitle).frame(width: 140, height: 140)
                        }
                        Spacer()
                    }
                    Button("Выбрать фото") { pickPhoto = true }
                    Button("Удалить обложку", role: .destructive) { image = nil; removeCover = true }
                }
                Section("Метаданные") {
                    TextField("Название", text: $draft.title)
                    TextField("Исполнитель", text: $draft.artist)
                    TextField("Альбом", text: $draft.album)
                    TextField("Жанр", text: Binding(get: { draft.genre ?? "" }, set: { draft.genre = $0 }))
                    TextField("Год", text: Binding(get: { draft.year ?? "" }, set: { draft.year = $0 })).keyboardType(.numberPad)
                }
                Section("Файл") {
                    Text(draft.fileName).font(.caption)
                    Label(draft.fileURL.pathExtension.uppercased(), systemImage: "doc")
                    Label(timeString(draft.duration), systemImage: "clock")
                    if let size = (try? FileManager.default.attributesOfItem(atPath: draft.fileURL.path))?[.size] as? NSNumber {
                        Text(ByteCountFormatter.string(fromByteCount: size.int64Value, countStyle: .file))
                    }
                }
            }
            .navigationTitle("Редактор трека")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") {
                        library.editTrack(draft, removeCover: removeCover)
                        if let data = image?.jpegData(compressionQuality: 0.92) {
                            library.updateCover(trackID: draft.id, imageData: data)
                        }
                        dismiss()
                    }.disabled(draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .sheet(isPresented: $pickPhoto) {
                PhotoPicker { selected in image = selected; removeCover = false; pickPhoto = false }
            }
        }
    }
}
