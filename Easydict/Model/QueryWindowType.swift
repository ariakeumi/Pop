//
//  QueryWindowType.swift
//  Easydict
//
//  Created by 戴藏龙 on 2024/1/13.
//  Copyright © 2024 izual. All rights reserved.
//

import Defaults
import Foundation

/// Raw values are part of the on-disk keys for window settings and service lists.
public enum QueryWindowType: Int, Defaults.Serializable, Sendable {
    case none = -1
    case fixed = 2

    // MARK: Internal

    var analyticsName: String {
        switch self {
        case .fixed: "fixed_window"
        case .none: "none_window"
        }
    }
}
