//
//  GlobalContext.swift
//  Easydict
//
//  Created by 戴藏龙 on 2024/1/25.
//  Copyright © 2024 izual. All rights reserved.
//

import Foundation

class GlobalContext {
    // MARK: Lifecycle

    private init() {
        reloadLLMServicesSubscribers()
    }

    // MARK: Internal

    static let shared = GlobalContext()

    /// Rebuilds configuration observers for stream services used by any window.
    func reloadLLMServicesSubscribers() {
        logInfo("reloadLLMServicesSubscribers")

        for service in services {
            service.cancelSubscribers()
        }
        let storage = LocalStorage.shared()
        var seenTypeIds = Set<String>()
        services = storage.allServiceTypes(.fixed).compactMap { typeId in
            guard seenTypeIds.insert(typeId).inserted,
                  QueryServiceFactory.shared.isStreamService(typeIdIfHave: typeId)
            else {
                return nil
            }
            return storage.service(typeId, windowType: .fixed) as? StreamService
        }
        for service in services {
            service.setupSubscribers()
        }
    }

    // MARK: Private

    // TODO: This code is not good, we should improve it later.

    /**
     We need stream services to observe LLM service subscribers for query
     windows and settings. `services` should keep a strong reference and not
     deallocate during the app lifecycle.

     Configuration notifications currently create new service instances.
     Cancel old subscribers before replacing services because old instances may
     be retained elsewhere.
     */
    private var services: [StreamService] = []
}
