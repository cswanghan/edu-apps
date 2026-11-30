import Foundation
import SQLite3

public enum ReadOnlySQLite {
    /// Execute one prepared read-only statement, binding each user value as text.
    public static func query(_ sql: String, parameters: [String] = [], at url: URL) throws -> [[String?]] {
        var database: OpaquePointer?
        let status = sqlite3_open_v2(url.path, &database, SQLITE_OPEN_READONLY | SQLITE_OPEN_FULLMUTEX, nil)
        defer { sqlite3_close(database) }
        guard status == SQLITE_OK, let database else { throw error(database) }

        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(database, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
            throw error(database)
        }
        defer { sqlite3_finalize(statement) }

        guard sqlite3_stmt_readonly(statement) == 1,
              sqlite3_bind_parameter_count(statement) == parameters.count
        else { throw ContentError.sqlite("Expected one read-only statement and matching bindings.") }

        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        for (offset, value) in parameters.enumerated() {
            guard sqlite3_bind_text(statement, Int32(offset + 1), value, -1, transient) == SQLITE_OK else {
                throw error(database)
            }
        }
        var rows: [[String?]] = []
        while true {
            switch sqlite3_step(statement) {
            case SQLITE_ROW:
                let values = (0..<sqlite3_column_count(statement)).map { index in
                    sqlite3_column_text(statement, index).map { String(cString: $0) }
                }
                rows.append(values)
            case SQLITE_DONE:
                return rows
            default:
                throw error(database)
            }
        }
    }

    private static func error(_ database: OpaquePointer?) -> ContentError {
        .sqlite(sqlite3_errmsg(database).map { String(cString: $0) } ?? "Cannot open database.")
    }
}
