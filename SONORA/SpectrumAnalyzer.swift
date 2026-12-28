import Foundation
import Accelerate

final class SpectrumAnalyzer {
    private let log2n: vDSP_Length = 10
    private lazy var setup = vDSP_create_fftsetup(log2n, FFTRadix(kFFTRadix2))
    private var window = [Float](repeating:0,count:1024)

    func analyze(_ samples: UnsafePointer<Float>, count: Int) -> [Float] {
        let n = min(1024,count)
        guard n > 0, let setup else { return Array(repeating:0,count:48) }
        if window.count != n { window = [Float](repeating:0,count:n) }
        var input = Array(UnsafeBufferPointer(start:samples,count:n))
        vDSP_hann_window(&window, vDSP_Length(n), Int32(vDSP_HANN_NORM))
        vDSP_vmul(input, 1, window, 1, &input, 1, vDSP_Length(n))
        var real = [Float](repeating:0,count:n/2)
        var imag = [Float](repeating:0,count:n/2)
        real.withUnsafeMutableBufferPointer { r in
            imag.withUnsafeMutableBufferPointer { i in
                var split = DSPSplitComplex(realp:r.baseAddress!, imagp:i.baseAddress!)
                input.withUnsafeBufferPointer { ptr in
                    ptr.baseAddress!.withMemoryRebound(to:DSPComplex.self, capacity:n/2) {
                        vDSP_ctoz($0, 2, &split, 1, vDSP_Length(n/2))
                    }
                }
                vDSP_fft_zrip(setup, &split, 1, log2n, FFTDirection(FFT_FORWARD))
                vDSP_zvmags(&split, 1, &real, 1, vDSP_Length(n/2))
            }
        }
        var result = [Float](repeating:0,count:48)
        let maxBin = max(2, real.count-1)
        for band in 0..<48 {
            let lower = max(1, Int(pow(Double(maxBin), Double(band)/48.0)))
            let upper = min(maxBin, max(lower+1, Int(pow(Double(maxBin), Double(band+1)/48.0))))
            let slice = real[lower..<upper]
            let peak = slice.max() ?? 0
            let db = 10 * log10(max(peak, 0.0000001))
            result[band] = max(0, min(1, (db + 75) / 75))
        }
        return result
    }
}
