import Combine
import UIKit
import Vision

/// Runs on-device text recognition over a receipt image. Protocol-backed so the
/// scan flow can be exercised with a fake; the Vision implementation is verified
/// by running the app (system framework, not unit-tested).
protocol OCRServicing {
    func recognizeText(in image: UIImage) -> AnyPublisher<[String], Error>
}

final class OCRService: OCRServicing {
    enum OCRError: Error { case invalidImage }

    func recognizeText(in image: UIImage) -> AnyPublisher<[String], Error> {
        Future<[String], Error> { promise in
            guard let cgImage = image.cgImage else {
                promise(.failure(OCRError.invalidImage))
                return
            }

            let request = VNRecognizeTextRequest { request, error in
                if let error {
                    promise(.failure(error))
                    return
                }
                let observations = request.results as? [VNRecognizedTextObservation] ?? []
                let lines = observations.compactMap { $0.topCandidates(1).first?.string }
                promise(.success(lines))
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true

            DispatchQueue.global(qos: .userInitiated).async {
                let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
                do {
                    try handler.perform([request])
                } catch {
                    promise(.failure(error))
                }
            }
        }
        .receive(on: DispatchQueue.main)
        .eraseToAnyPublisher()
    }
}
