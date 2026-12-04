import Foundation

/// Enlistment branches, with the AFQT minimums each service published at build time.
enum Branch: String, CaseIterable, Codable, Identifiable, Hashable {
    case army, navy, airForce, marines, coastGuard, spaceForce, armyGuard, airGuard

    var id: String { rawValue }

    var name: String {
        switch self {
        case .army: return "U.S. Army"
        case .navy: return "U.S. Navy"
        case .airForce: return "U.S. Air Force"
        case .marines: return "U.S. Marine Corps"
        case .coastGuard: return "U.S. Coast Guard"
        case .spaceForce: return "U.S. Space Force"
        case .armyGuard: return "Army National Guard"
        case .airGuard: return "Air National Guard"
        }
    }

    var shortName: String {
        switch self {
        case .army: return "Army"
        case .navy: return "Navy"
        case .airForce: return "Air Force"
        case .marines: return "Marines"
        case .coastGuard: return "Coast Guard"
        case .spaceForce: return "Space Force"
        case .armyGuard: return "Army Guard"
        case .airGuard: return "Air Guard"
        }
    }

    /// High-school-diploma (Tier 1) AFQT minimum, as published by the service.
    var minimumAFQT: Int {
        switch self {
        case .army, .armyGuard: return 31
        case .navy: return 31
        case .airForce, .airGuard: return 31
        case .marines: return 31
        case .coastGuard: return 32
        case .spaceForce: return 36
        }
    }

    /// AFQT floor when joining without a traditional high-school diploma.
    var alternateMinimumAFQT: Int? {
        switch self {
        case .army, .armyGuard: return nil
        case .navy: return 50
        case .airForce, .airGuard: return 50
        case .marines: return 50
        case .coastGuard: return 47
        case .spaceForce: return 50
        }
    }

    var policyNote: String {
        switch self {
        case .army:
            return "Army requires an AFQT of at least 31 for Tier 1 applicants. The Future Soldier Preparatory Course academic track can start at 21 with a goal of 31 or higher before shipping."
        case .navy:
            return "Navy requires 31 for Tier 1, and 50 for Tier 2. A Tier 1 applicant scoring below 50 is still eligible, but the Navy requires a Tier 1 credential in that range."
        case .airForce:
            return "Air Force recruiting publishes 31 for high-school seniors and graduates. DAFMAN 36-2032 sets 36 with a component option to enlist otherwise-qualified applicants at 31, so treat 31 as the floor and confirm with a recruiter."
        case .marines:
            return "Marine Corps requires 31 with a traditional high-school diploma and 50 with a GED or non-traditional diploma."
        case .coastGuard:
            return "Coast Guard requires 32 for entry. A GED applicant needs 47 and accessions approval, so a diploma path is simpler."
        case .spaceForce:
            return "Space Force requires 36, or 31 where the component allows it. A GED applicant needs 50."
        case .armyGuard:
            return "Army National Guard follows Army accession policy (AR 601-210): AFQT 31 with a diploma. State education benefits are separate and are listed under your state."
        case .airGuard:
            return "Air National Guard follows Department of the Air Force policy. Published recruiting guidance uses 31; DAFMAN 36-2032 sets 36 with a component option at 31."
        }
    }

    var sourceName: String {
        switch self {
        case .army, .armyGuard: return "AR 601-210 / goarmy.com"
        case .navy: return "Navy Recruiting Manual 1130.8Q"
        case .airForce, .airGuard: return "DAFMAN 36-2032 / airforce.com"
        case .marines: return "marines.com/become/requirements"
        case .coastGuard: return "COMDTINST 1100.2I / gocoastguard.com"
        case .spaceForce: return "DAFMAN 36-2032 / spaceforce.com"
        }
    }

    /// The line-score composites this service publishes, in display order.
    var composites: [CompositeSpec] {
        switch self {
        case .army, .armyGuard:
            return [CompositeSpec(name: "GT", detail: "General Technical", kind: .armyGT)]
        case .navy:
            return [
                CompositeSpec(name: "GT", detail: "General Technical", kind: .navySum([.ve, .sub(.ar)])),
                CompositeSpec(name: "EL", detail: "Electronics", kind: .navySum([.sub(.gs), .sub(.ar), .sub(.mk), .sub(.ei)])),
                CompositeSpec(name: "BEE", detail: "Basic Electricity & Electronics", kind: .navySum([.sub(.gs), .sub(.ar), .sub(.mk), .sub(.mk)])),
                CompositeSpec(name: "ENG", detail: "Engineering", kind: .navySum([.autoShop, .sub(.mk)])),
                CompositeSpec(name: "MEC", detail: "Mechanical", kind: .navySum([.sub(.ar), .autoShop, .sub(.mc)])),
                CompositeSpec(name: "MEC2", detail: "Mechanical, alternate", kind: .navySum([.sub(.ar), .sub(.mc), .sub(.ao)])),
                CompositeSpec(name: "NUC", detail: "Nuclear", kind: .navySum([.ve, .sub(.ar), .sub(.mk), .sub(.mc)])),
                CompositeSpec(name: "OPS", detail: "Operations", kind: .navySum([.ve, .sub(.ar), .sub(.mk), .sub(.ao)])),
                CompositeSpec(name: "HM", detail: "Hospital Corpsman", kind: .navySum([.ve, .sub(.gs), .sub(.mk)])),
                CompositeSpec(name: "ADM", detail: "Administrative", kind: .navySum([.ve, .sub(.mk)]))
            ]
        case .airForce, .airGuard:
            return [
                CompositeSpec(name: "M", detail: "Mechanical", kind: .airForceMAGE(.mechanical)),
                CompositeSpec(name: "A", detail: "Administrative", kind: .airForceMAGE(.administrative)),
                CompositeSpec(name: "G", detail: "General", kind: .airForceMAGE(.general)),
                CompositeSpec(name: "E", detail: "Electronics", kind: .airForceMAGE(.electronics))
            ]
        case .marines:
            return [
                CompositeSpec(name: "GT", detail: "General Technical", kind: .marineGT),
                CompositeSpec(name: "MM", detail: "Mechanical Maintenance", kind: .marineMM),
                CompositeSpec(name: "EL", detail: "Electrical", kind: .marineEL),
                CompositeSpec(name: "CL", detail: "Clerical", kind: .marineCL)
            ]
        case .coastGuard:
            return [
                CompositeSpec(name: "BM/ME", detail: "Boatswain's Mate / Maritime Enforcement", kind: .coastGuard([.ve, .sub(.ar)], 100)),
                CompositeSpec(name: "ET", detail: "Electronics Technician", kind: .coastGuard([.sub(.mk), .sub(.ei), .sub(.gs)], 162)),
                CompositeSpec(name: "CS", detail: "Cyber Mission Specialist", kind: .coastGuard([.sub(.ar), .ve], 110)),
                CompositeSpec(name: "OCS", detail: "Officer Candidate School", kind: .coastGuard([.ve, .sub(.ar)], 110))
            ]
        case .spaceForce:
            return [
                CompositeSpec(name: "G", detail: "General", kind: .airForceMAGE(.general)),
                CompositeSpec(name: "E", detail: "Electronics", kind: .airForceMAGE(.electronics)),
                CompositeSpec(name: "M", detail: "Mechanical", kind: .airForceMAGE(.mechanical))
            ]
        }
    }
}

struct CompositeSpec: Identifiable, Hashable {
    let name: String
    let detail: String
    let kind: CompositeKind
    var id: String { name + detail }
}

/// One addend in a published composite: the VE verbal composite, a single
/// subtest standard score, or the combined Auto & Shop (AS) score.
enum CompositeTerm: Hashable {
    case ve
    case sub(Subtest)
    case autoShop
}

enum CompositeKind: Hashable {
    case armyGT
    case navySum([CompositeTerm])
    case airForceMAGE(AirForceCategory)
    case marineGT
    case marineMM
    case marineEL
    case marineCL
    case coastGuard([CompositeTerm], Int)
}

enum AirForceCategory: Hashable {
    case mechanical, administrative, general, electronics
}
