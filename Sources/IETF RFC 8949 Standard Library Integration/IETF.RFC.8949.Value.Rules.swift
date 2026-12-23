import IETF_RFC_8949

extension IETF.RFC.`8949`.Value {

    struct Rules {

        let keys: IETF.RFC.`8949`.Keys

        let forms: [ObjectIdentifier: IETF.RFC.`8949`.Representation.Form]

        init(keys: IETF.RFC.`8949`.Keys, representations: [IETF.RFC.`8949`.Representation]) {
            self.keys = keys
            self.forms = Dictionary(representations.map { ($0.type, $0.form) }, uniquingKeysWith: { $1 })
        }
    }
}
