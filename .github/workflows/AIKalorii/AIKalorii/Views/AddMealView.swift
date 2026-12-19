import SwiftUI
import PhotosUI
import UIKit

/// Лист добавления приёма пищи через ИИ: фото и/или текст → запрос → проверка → сохранение.
struct AddMealView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppSettings.self) private var settings

    @State private var viewModel: AddMealViewModel
    @State private var photoItem: PhotosPickerItem?
    @State private var didPrepareInitialFocus = false
    @FocusState private var isTextFocused: Bool

    private static let suggestions = [
        "2 жареных яйца, тост с авокадо и латте без сахара",
        "Куриная грудка с рисом",
        "Борщ со сметаной и хлебом",
        "Творог с ягодами"
    ]

    init(preferredFocus: AddMealFocus, defaultDate: Date) {
        _viewModel = State(
            initialValue: AddMealViewModel(
                preferredFocus: preferredFocus,
                defaultDate: defaultDate
            )
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                inputView
            }
            .navigationTitle("Добавить приём пищи")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Отмена") {
                        dismiss()
                    }
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textSecondary)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Готово") {
                        isTextFocused = false
                        Keyboard.dismiss()
                    }
                    .font(.system(size: 16, weight: .semibold))
                }
            }
            .navigationDestination(item: $viewModel.pendingDraft) { draft in
                AnalyzeReviewView(draft: draft, viewModel: viewModel) {
                    dismiss()
                }
            }
        }
        .environment(\.locale, RussianLocale.locale)
        .preferredColorScheme(.dark)
        .fullScreenCover(isPresented: $viewModel.isCameraPresented) {
            CameraPicker(
                onImage: { image in
                    viewModel.selectedImage = image
                    viewModel.isCameraPresented = false
                },
                onCancel: {
                    viewModel.isCameraPresented = false
                }
            )
            .ignoresSafeArea()
        }
        .alert("Ошибка", isPresented: errorAlertBinding) {
            Button("Понятно", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .task {
            guard !didPrepareInitialFocus else { return }
            didPrepareInitialFocus = true
            await prepareInitialFocus()
        }
    }

    // MARK: - Ввод

    private var inputView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                photoCard
                textCard
                if !settings.ai.hasAPIKey {
                    apiKeyHint
                }
                actionButtons
                privacyNote
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var photoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                CardTitle(title: "Фото блюда", systemImage: "camera.fill", tint: Theme.accentCyan)
                Spacer()
                optionalTag
            }

            if let image = viewModel.selectedImage {
                selectedPhotoView(image)
            } else {
                emptyPhotoPicker
            }
        }
        .glassCard(cornerRadius: 24, padding: 16, tint: Theme.accentCyan)
        .overlay {
            if viewModel.isLoadingPhoto {
                ZStack {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Color.black.opacity(0.25))
                    ProgressView()
                        .controlSize(.regular)
                        .tint(Theme.accentCyan)
                        .padding(16)
                        .background(.ultraThinMaterial, in: Circle())
                }
            }
        }
        .onChange(of: photoItem) { _, newItem in
            handlePhotoSelection(newItem)
        }
    }

    private var optionalTag: some View {
        Text("необязательно")
            .font(.system(size: 12, weight: .medium, design: .rounded))
            .foregroundStyle(Theme.textTertiary)
    }

    private func selectedPhotoView(_ image: UIImage) -> some View {
        VStack(spacing: 10) {
            ZStack(alignment: .topTrailing) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: 230)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                    }

                Button {
                    withAnimation(.easeOut(duration: 0.2)) {
                        viewModel.selectedImage = nil
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background {
                            Circle()
                                .fill(Color.black.opacity(0.58))
                                .overlay {
                                    Circle().strokeBorder(Color.white.opacity(0.25), lineWidth: 1)
                                }
                        }
                }
                .buttonStyle(.plain)
                .padding(10)
                .accessibilityLabel(Text("Убрать фото"))
            }

            HStack(spacing: 10) {
                PhotosPicker(selection: $photoItem, matching: .images, photoLibrary: .shared()) {
                    smallPickerLabel(title: "Заменить из галереи", systemImage: "photo.on.rectangle.angled")
                }
                .buttonStyle(.plain)

                Button {
                    openCamera()
                } label: {
                    smallPickerLabel(title: "Снять заново", systemImage: "camera.fill")
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func smallPickerLabel(title: String, systemImage: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.system(size: 13, weight: .semibold))
            Text(title)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .foregroundStyle(Theme.textPrimary)
        .frame(maxWidth: .infinity)
        .frame(height: 42)
        .background {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white.opacity(0.08))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
                }
        }
    }

    private var emptyPhotoPicker: some View {
        VStack(spacing: 12) {
            VStack(spacing: 8) {
                Image(systemName: "camera.viewfinder")
                    .font(.system(size: 36, weight: .regular))
                    .foregroundStyle(Theme.accentCyan)
                Text("Добавьте фото блюда")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                Text("Сфоткайте еду сейчас или выберите готовое фото из галереи. Можно добавить и текстовое описание.")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, 12)
            .background {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white.opacity(0.04))
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(
                                Color.white.opacity(0.22),
                                style: StrokeStyle(lineWidth: 1.2, dash: [7, 6])
                            )
                    }
            }

            HStack(spacing: 10) {
                PhotosPicker(selection: $photoItem, matching: .images, photoLibrary: .shared()) {
                    HStack(spacing: 7) {
                        Image(systemName: "photo.on.rectangle.angled")
                        Text("Из галереи")
                    }
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.inkOnAccent)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Theme.accentCyan, Theme.accentViolet],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.30), lineWidth: 1)
                            }
                    }
                }
                .buttonStyle(.plain)

                Button {
                    openCamera()
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "camera.fill")
                        Text("Сфоткать")
                    }
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.white.opacity(0.09))
                            .overlay {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                            }
                    }
                }
                .buttonStyle(.plain)
            }

            if !CameraPicker.isAvailable {
                Text("Камера недоступна на этом устройстве (например, в симуляторе) — используйте галерею.")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var textCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                CardTitle(title: "Описание текстом", systemImage: "text.bubble.fill", tint: Theme.accentViolet)
                Spacer()
                optionalTag
            }

            TextField(
                "Например: 2 жареных яйца, тост с авокадо и латте без сахара",
                text: $viewModel.text,
                axis: .vertical
            )
            .lineLimit(3...6)
            .font(.system(size: 15, weight: .medium, design: .rounded))
            .foregroundStyle(Theme.textPrimary)
            .tint(Theme.accentCyan)
            .focused($isTextFocused)
            .glassField(cornerRadius: 16, padding: 14)
            .onChange(of: viewModel.text) { _, newValue in
                if newValue.count > 600 {
                    viewModel.text = String(newValue.prefix(600))
                }
            }

            Text("Можно отправить только фото, только текст или всё вместе. Перед отправкой фото сжимается: JPEG, до 1024 px по большей стороне, качество 0.7.")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Self.suggestions, id: \.self) { suggestion in
                        Button {
                            isTextFocused = false
                            viewModel.text = suggestion
                        } label: {
                            Text(suggestion)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(Theme.textSecondary)
                                .lineLimit(1)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 7)
                                .background {
                                    Capsule(style: .continuous)
                                        .fill(Color.white.opacity(0.07))
                                        .overlay {
                                            Capsule(style: .continuous)
                                                .strokeBorder(Color.white.opacity(0.13), lineWidth: 1)
                                        }
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 1)
            }
        }
        .glassCard(cornerRadius: 24, padding: 16, tint: Theme.accentViolet)
    }

    private var apiKeyHint: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "key.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Theme.accentAmber)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 3) {
                Text("API-ключ не указан")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                Text("Добавьте ключ, Base URL и модель в «Настройках» → «ИИ». Либо нажмите «Тест без API» — демо-режим работает без ключа и сети.")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Theme.accentAmber.opacity(0.10))
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Theme.accentAmber.opacity(0.30), lineWidth: 1)
                }
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            Button {
                isTextFocused = false
                Keyboard.dismiss()
                Task {
                    await viewModel.analyze(configuration: settings.ai)
                }
            } label: {
                HStack(spacing: 8) {
                    if viewModel.isAnalyzing {
                        ProgressView()
                            .controlSize(.small)
                            .tint(Theme.inkOnAccent)
                        Text("Анализируем…")
                    } else {
                        Image(systemName: "sparkles")
                        Text("Распознать с ИИ")
                    }
                }
            }
            .buttonStyle(
                AccentButtonStyle(
                    gradient: [Theme.accentCyan, Theme.accentViolet],
                    cornerRadius: 22,
                    height: 54
                )
            )
            .disabled(!viewModel.canAnalyze)
            .opacity(viewModel.canAnalyze || viewModel.isAnalyzing ? 1 : 0.55)

            Button {
                isTextFocused = false
                Keyboard.dismiss()
                Task {
                    await viewModel.analyzeDemo()
                }
            } label: {
                HStack(spacing: 8) {
                    if viewModel.isDemoLoading {
                        ProgressView()
                            .controlSize(.small)
                            .tint(Theme.textPrimary)
                        Text("Готовим демо-результат…")
                    } else {
                        Image(systemName: "flask.fill")
                        Text("Тест без API")
                    }
                }
            }
            .buttonStyle(SecondaryButtonStyle(cornerRadius: 22, height: 50))
            .disabled(viewModel.isBusy || !viewModel.hasInput)
            .opacity((viewModel.isBusy || !viewModel.hasInput) && !viewModel.isDemoLoading ? 0.55 : 1)

            if !viewModel.hasInput {
                Text("Добавьте фото или введите описание блюда, чтобы продолжить.")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.textTertiary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var privacyNote: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.textTertiary)
                .padding(.top, 1)
            Text("Фото и описание отправляются только на выбранный вами сервер ИИ в момент нажатия «Распознать с ИИ». Записи дневника хранятся локально на устройстве.")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }

    // MARK: - Действия

    private var errorAlertBinding: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    viewModel.errorMessage = nil
                }
            }
        )
    }

    private func openCamera() {
        isTextFocused = false
        Keyboard.dismiss()
        if CameraPicker.isAvailable {
            viewModel.isCameraPresented = true
        } else {
            viewModel.errorMessage = "Камера недоступна на этом устройстве. Выберите фото из галереи."
        }
    }

    private func handlePhotoSelection(_ item: PhotosPickerItem?) {
        guard let item else { return }
        viewModel.isLoadingPhoto = true
        Task {
            defer {
                viewModel.isLoadingPhoto = false
                photoItem = nil
            }
            do {
                if let data = try await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    viewModel.selectedImage = image
                } else {
                    viewModel.errorMessage = "Не удалось загрузить выбранное фото. Попробуйте выбрать другое."
                }
            } catch {
                viewModel.errorMessage = "Не удалось загрузить выбранное фото. Попробуйте выбрать другое."
            }
        }
    }

    @MainActor
    private func prepareInitialFocus() async {
        guard viewModel.pendingDraft == nil else { return }
        switch viewModel.preferredFocus {
        case .text:
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard !Task.isCancelled else { return }
            isTextFocused = true
        case .photo:
            if CameraPicker.isAvailable {
                // Ждём, пока завершится анимация открытия листа, иначе полноэкранная
                // камера может не успеть презентоваться поверх него.
                try? await Task.sleep(nanoseconds: 550_000_000)
                guard !Task.isCancelled else { return }
                if viewModel.selectedImage == nil && !viewModel.isCameraPresented {
                    viewModel.isCameraPresented = true
                }
            }
        }
    }
}
