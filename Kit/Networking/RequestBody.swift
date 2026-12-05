import Foundation

/// What a request carries in its body.
public enum RequestBody: Sendable {
    /// A value sent as JSON with snake case keys.
    case json(any Encodable & Sendable)
    /// A form that uploads files.
    case multipart(MultipartForm)
}

/// A `multipart/form-data` body with one or several files and plain values.
public struct MultipartForm: Sendable {
    /// One file of the form.
    public struct File: Sendable {
        /// Name of the form field.
        public let field: String
        /// File name reported to the server.
        public let fileName: String
        /// Media type of the file.
        public let mimeType: String
        /// Contents of the file.
        public let data: Data

        public init(field: String, fileName: String, mimeType: String, data: Data) {
            self.field = field
            self.fileName = fileName
            self.mimeType = mimeType
            self.data = data
        }
    }

    /// The files in the order they are sent; never empty.
    public let files: [File]
    /// Plain values sent along, by the name of their field.
    public let values: [String: String]
    /// Separator between the parts; must not occur in the files.
    public let boundary: String

    public init(files: [File], values: [String: String] = [:], boundary: String = "Boundary-\(UUID().uuidString)") {
        self.files = files
        self.values = values
        self.boundary = boundary
    }

    /// A form with a single file.
    public init(field: String, fileName: String, mimeType: String, data: Data, boundary: String = "Boundary-\(UUID().uuidString)") {
        self.init(files: [File(field: field, fileName: fileName, mimeType: mimeType, data: data)], boundary: boundary)
    }

    /// Name of the field of the first file.
    public var field: String {
        files.first?.field ?? ""
    }

    /// File name of the first file.
    public var fileName: String {
        files.first?.fileName ?? ""
    }

    /// Media type of the first file.
    public var mimeType: String {
        files.first?.mimeType ?? ""
    }

    /// Contents of the first file.
    public var data: Data {
        files.first?.data ?? Data()
    }

    /// Value of the `Content-Type` header.
    var contentType: String {
        "multipart/form-data; boundary=\(boundary)"
    }

    /// The encoded body: the values by name, then the files.
    var encoded: Data {
        var body = Data()
        for (name, value) in values.sorted(by: { $0.key < $1.key }) {
            body.append(Data("--\(boundary)\r\n".utf8))
            body.append(Data("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n".utf8))
        }
        for file in files {
            body.append(Data("--\(boundary)\r\n".utf8))
            body.append(Data("Content-Disposition: form-data; name=\"\(file.field)\"; filename=\"\(file.fileName)\"\r\n".utf8))
            body.append(Data("Content-Type: \(file.mimeType)\r\n\r\n".utf8))
            body.append(file.data)
            body.append(Data("\r\n".utf8))
        }
        body.append(Data("--\(boundary)--\r\n".utf8))
        return body
    }
}
