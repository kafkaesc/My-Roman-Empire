//
//  ModelContextAndSaveOrRollBack.swift
//  MyRomanEmpire
//

import SwiftData

extension ModelContext {
    /// Saves, or if saving fails, undoes every unsaved change and rethrows,
    /// so what's on screen still matches what's stored. Every change is saved
    /// as it's made, so only the change that failed is undone.
    func saveOrRollBack() throws {
        do {
            try save()
        } catch {
            rollback()
            throw error
        }
    }
}
