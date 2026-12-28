import Foundation

struct EQBand: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var frequency: Float
    var gain: Float
    var bandwidth: Float = 1.0
    var isEnabled: Bool = true
}

struct EqualizerPreset: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var category: String
    var description: String
    var gains: [Float]
    var preamp: Float = 0
    var isBuiltIn: Bool = true

    static let frequencies10: [Float] = [31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
    static let frequencies20: [Float] = [25, 40, 63, 100, 160, 250, 400, 630, 1000, 1600, 2500, 4000, 6300, 8000, 10000, 12500, 14000, 16000, 18000, 20000]

    static let builtIns: [EqualizerPreset] = [
        .init(id:"flat", name:"Flat", category:"General", description:"No tonal shaping.", gains:Array(repeating:0,count:10)),
        .init(id:"balanced", name:"Balanced", category:"General", description:"A restrained, all-round starting point.", gains:[1,1,0.5,0,0,0,0.5,1,1,0.5]),
        .init(id:"warm", name:"Warm", category:"General", description:"Fuller low mids with relaxed upper treble.", gains:[2,2,1.5,1,0.5,0,-0.5,-1,-1,-1]),
        .init(id:"bright", name:"Bright", category:"General", description:"Adds presence and air.", gains:[-1,-1,-0.5,0,0,0.5,1,2,2,2]),
        .init(id:"studio", name:"Studio Neutral", category:"Music", description:"A neutral reference curve; use Flat for strict bypass.", gains:[0,0,0,0,0,0,0,0,0,0]),
        .init(id:"rock", name:"Classic Rock", category:"Music", description:"Punchy drums and forward guitars.", gains:[3,2,1,0,-1,-0.5,1,2,2,1]),
        .init(id:"metal", name:"Heavy Metal", category:"Music", description:"Tighter lows, defined guitars and controlled highs.", gains:[2,2,0,-1,-1,0,2,2,1,0]),
        .init(id:"pop", name:"Pop", category:"Music", description:"Polished low end and vocal presence.", gains:[2,1,0,-1,-1,0,1,1.5,2,1.5]),
        .init(id:"classical", name:"Classical", category:"Music", description:"Open presentation with gentle low-end support.", gains:[1,1,0.5,0,0,0,0.5,1,1,1]),
        .init(id:"acoustic", name:"Acoustic", category:"Music", description:"Brings out string texture and body.", gains:[1,1,0,0,0,1,1.5,1.5,1,0.5]),
        .init(id:"jazz", name:"Classic Jazz", category:"Jazz", description:"Warm bass, natural mids and cymbal detail.", gains:[2,1.5,1,0,0,0,0.5,1,1.5,1]),
        .init(id:"smoothjazz", name:"Smooth Jazz", category:"Jazz", description:"Silky upper mids and a relaxed top end.", gains:[1.5,1,0.5,0,0,0,-0.5,0.5,1,0.5]),
        .init(id:"vocaljazz", name:"Vocal Jazz", category:"Jazz", description:"Intimate vocal presence and upright-bass warmth.", gains:[1,1,0.5,0,0,1,1.5,1,0.5,0]),
        .init(id:"edm", name:"EDM", category:"Electronic", description:"Energetic sub and crisp high frequencies.", gains:[4,3,1,-1,-1,0,1,2,2,2]),
        .init(id:"techno", name:"Techno", category:"Electronic", description:"Solid kick weight and clear percussion.", gains:[3,3,1,0,-1,-1,0,1,1.5,1]),
        .init(id:"house", name:"House", category:"Electronic", description:"Rounded bass and lively presence.", gains:[3,2,1,0,-0.5,0,0.5,1,1.5,1]),
        .init(id:"synthwave", name:"Synthwave", category:"Electronic", description:"Wide-feeling, glossy retro tone.", gains:[2,2,1,0,0,1,1,2,2,2]),
        .init(id:"malevoice", name:"Male Voice", category:"Vocals", description:"Reduces muddiness and supports speech intelligibility.", gains:[-1,-1,-1,0,1,2,2,1,0,-1]),
        .init(id:"femalevoice", name:"Female Voice", category:"Vocals", description:"Adds articulation while keeping sibilance in check.", gains:[-1,-1,0,0,0,1,2,1.5,0.5,-1]),
        .init(id:"podcast", name:"Podcast", category:"Vocals", description:"Speech-focused tone for spoken-word material.", gains:[-2,-1,0,1,1,2,2,1,0,-2]),
        .init(id:"cinema", name:"Cinema", category:"Cinema", description:"Broad, cinematic balance for mixed content.", gains:[3,2,1,0,-1,0,1,1,1,0]),
        .init(id:"dialogue", name:"Cinema Dialogue", category:"Cinema", description:"Prioritizes dialogue clarity over low-frequency impact.", gains:[-3,-2,-1,0,1,2,2,1,0,-1]),
        .init(id:"action", name:"Cinema Impact", category:"Cinema", description:"Adds weight and impact; keep volume sensible.", gains:[4,3,1,-1,-1,0,0.5,1,1,0]),
        .init(id:"deepbass", name:"Deep Bass", category:"Bass", description:"Sub-bass emphasis; playback system dependent.", gains:[5,4,3,1,0,-1,-1,0,0,0]),
        .init(id:"punchybass", name:"Punchy Bass", category:"Bass", description:"Kick and bass attack without excessive sub.", gains:[2,3,2,0,-1,0,1,1,0,0]),
        .init(id:"vinyl", name:"Vinyl", category:"Vintage", description:"A gentle, warm vintage-inspired tilt.", gains:[2,1,1,0,0,-0.5,-0.5,0,0.5,-1]),
        .init(id:"seventies", name:"70s", category:"Vintage", description:"Warm low mids and softened extreme highs.", gains:[2,1,1,1,0,0,-0.5,0,0.5,-1]),
        .init(id:"eighties", name:"80s", category:"Vintage", description:"Bright, punchy and forward.", gains:[2,1,0,-1,-1,1,2,2,2,1]),
        .init(id:"nineties", name:"90s", category:"Vintage", description:"A slightly scooped, energetic curve.", gains:[2,2,1,0,-1,-1,1,2,1,0]),
        .init(id:"headphone", name:"Headphone Detail", category:"Headphones", description:"A modest clarity-oriented starting point.", gains:[1,1,0,0,0,0.5,1,1,0.5,0]),
        .init(id:"open", name:"Open", category:"Headphones", description:"Gentle upper-frequency lift.", gains:[0,0,0,0,0,0.5,1,1,1,1]),
        .init(id:"warmhead", name:"Warm Headphones", category:"Headphones", description:"Fuller body with a relaxed top end.", gains:[2,1.5,1,0.5,0,0,-0.5,-0.5,-1,-1])
    ]
}
