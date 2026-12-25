import DictationKit
import Foundation
import WhisperKit

func printUsage() -> Never {
    print("""
    kullanım:
      dictation-cli models
      dictation-cli download <varyant>
      dictation-cli delete <varyant>
      dictation-cli transcribe <ses-dosyası> [tr-en|tr|en|auto] [varyant]
    """)
    exit(2)
}

func requireModel(_ variant: String) -> WhisperModel {
    guard let model = ModelCatalog.model(for: variant) else {
        print("bilinmeyen varyant: \(variant)")
        exit(2)
    }
    return model
}

func megabytes(_ bytes: Int64) -> String {
    String(format: "%.0f MB", Double(bytes) / 1_000_000)
}

let arguments = Array(CommandLine.arguments.dropFirst())
guard let command = arguments.first else { printUsage() }

switch command {
case "models":
    for model in ModelCatalog.models {
        let state = ModelStore.isInstalled(model) ? "indirilmiş" : "yok (\(megabytes(ModelStore.installedBytes(model))) var)"
        print("\(model.variant.padding(toLength: 34, withPad: " ", startingAt: 0)) \(megabytes(model.sizeBytes).padding(toLength: 9, withPad: " ", startingAt: 0)) \(state)")
    }
    print("diskte toplam: \(megabytes(ModelStore.totalBytesOnDisk()))")

case "download":
    guard arguments.count > 1 else { printUsage() }
    let model = requireModel(arguments[1])
    let started = Date()
    try await ModelStore.download(model) { fraction in
        FileHandle.standardError.write(Data(String(format: "\rindirme %%%.0f", fraction * 100).utf8))
    }
    print(String(format: "\nbitti: %.1f sn, tam mı: %@", Date().timeIntervalSince(started), ModelStore.isInstalled(model) ? "evet" : "hayır"))

case "cancel-test":
    guard arguments.count > 2, let delay = Double(arguments[2]) else { printUsage() }
    let model = requireModel(arguments[1])
    let task = Task {
        try await ModelStore.download(model) { _ in }
    }
    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
    let cancelStarted = Date()
    task.cancel()
    do {
        try await task.value
        print("tamamlandı (iptal işe yaramadı)")
    } catch {
        print(String(format: "iptal sonrası %.1f sn içinde bitti: %@", Date().timeIntervalSince(cancelStarted), String(describing: type(of: error))))
    }
    print("diskte: \(megabytes(ModelStore.installedBytes(model)))")

case "delete":
    guard arguments.count > 1 else { printUsage() }
    let model = requireModel(arguments[1])
    try ModelStore.delete(model)
    print("silindi, kalan: \(megabytes(ModelStore.installedBytes(model)))")

case "transcribe":
    guard arguments.count > 1 else { printUsage() }
    let language = arguments.count > 2 ? (DictationLanguage(rawValue: arguments[2]) ?? .turkish) : .turkish
    let model = requireModel(arguments.count > 3 ? arguments[3] : ModelCatalog.defaultVariant)
    guard ModelStore.isInstalled(model) else {
        print("model indirilmemiş: \(model.variant)")
        exit(1)
    }
    let transcriber = Transcriber()
    let loadStarted = Date()
    try await transcriber.load(model: model)
    print(String(format: "model hazır: %.1f sn", Date().timeIntervalSince(loadStarted)))
    let samples = try AudioProcessor.loadAudioAsFloatArray(fromPath: arguments[1])
    let transcribeStarted = Date()
    let text = try await transcriber.transcribe(samples: samples, language: language, terms: Vocabulary.standard.terms)
    print(String(format: "çeviri: %.1f sn (%.1f sn ses)", Date().timeIntervalSince(transcribeStarted), Double(samples.count) / 16_000))
    print("[\(language.rawValue)] \(text)")

case "score":
    guard arguments.count > 1 else { printUsage() }
    let model = requireModel(ModelCatalog.defaultVariant)
    let transcriber = Transcriber()
    try await transcriber.load(model: model)
    let samples = try AudioProcessor.loadAudioAsFloatArray(fromPath: arguments[1])
    for code in ["tr", "en"] {
        let result = try await transcriber.score(samples: samples, languageCode: code)
        print(String(format: "%@ %.3f | %@", code, result.avgLogprob, result.text))
    }

default:
    printUsage()
}
