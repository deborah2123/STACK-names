;; ======================================================
;; Name Service Smart Contract
;; A decentralized ENS-style registry for Stacks
;; Compatible with Clarinet and Stacks CLI
;; ======================================================

(define-constant REGISTRATION-FEE u1000000)     ;; 1 STX = 1_000_000 microSTX
(define-constant REGISTRATION-YEARS u1)         ;; Default registration duration (1 year)
(define-constant BLOCKS-PER-YEAR u52560)        ;; Approx 10 minutes per block
(define-constant ERR-NAME-TAKEN (err u100))
(define-constant ERR-NOT-OWNER (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-NAME-EXPIRED (err u103))
(define-constant ERR-FEE (err u104))
(define-constant ERR-INVALID-NAME (err u105))
(define-constant ERR-INVALID-DATA (err u106))

;; ------------------------------------------------------
;; Data Structures
;; ------------------------------------------------------

;; Registry of names
(define-map name-registry
  { name: (string-utf8 48) }
  {
    owner: principal,
    data: (optional (string-utf8 256)),
    expires: uint
  })

;; Reverse lookup map (owner -> name)
(define-map reverse-registry
  { owner: principal }
  { name: (string-utf8 48) })

;; ------------------------------------------------------
;; Helpers
;; ------------------------------------------------------

(define-private (is-expired? (record { owner: principal, data: (optional (string-utf8 256)), expires: uint }))
  (>= burn-block-height (get expires record)))

(define-private (check-owner (name-entry (optional { owner: principal, data: (optional (string-utf8 256)), expires: uint })))
  (match name-entry
    record (if (is-eq tx-sender (get owner record))
              (ok record)
              ERR-NOT-OWNER)
    ERR-NOT-FOUND))

(define-private (check-name-available (name-entry (optional { owner: principal, data: (optional (string-utf8 256)), expires: uint })))
  (match name-entry
    record (if (not (is-expired? record))
              ERR-NAME-TAKEN
              (ok true))
    (ok true)))

;; Get name info from registry
(define-private (get-name-info (name (string-utf8 48)))
  (map-get? name-registry { name: name }))

;; ------------------------------------------------------
;; Public Functions
;; ------------------------------------------------------

;; Register a new name
(define-public (register (name (string-utf8 48)))
  (match (as-max-len? name u48)
    validated-name
      (let ((current-entry (map-get? name-registry { name: validated-name })))
        (try! (check-name-available current-entry))
        (try! (stx-transfer? REGISTRATION-FEE tx-sender (as-contract tx-sender)))
        (let ((expiry (+ burn-block-height (* BLOCKS-PER-YEAR REGISTRATION-YEARS))))
          (map-set name-registry { name: validated-name }
                   { owner: tx-sender, data: none, expires: expiry })
          (map-set reverse-registry { owner: tx-sender } { name: validated-name })
          (ok { name: validated-name, expires: expiry })))
    ERR-INVALID-NAME))

;; Renew a name for another year
(define-public (renew (name (string-utf8 48)))
  (match (as-max-len? name u48)
    validated-name
      (let ((current-entry (map-get? name-registry { name: validated-name })))
        (let ((record (try! (check-owner current-entry))))
          (try! (stx-transfer? REGISTRATION-FEE tx-sender (as-contract tx-sender)))
          (let ((new-expiry (+ (get expires record) (* BLOCKS-PER-YEAR REGISTRATION-YEARS))))
            (map-set name-registry { name: validated-name }
                     { owner: tx-sender, data: (get data record), expires: new-expiry })
            (ok new-expiry))))
    ERR-INVALID-NAME))

;; Update metadata for a name (like IPFS hash, JSON link, etc.)
(define-public (update-data (name (string-utf8 48)) (data (string-utf8 256)))
  (match (as-max-len? name u48)
    validated-name
      (match (as-max-len? data u256)
        validated-data
          (let ((current-entry (map-get? name-registry { name: validated-name })))
            (let ((record (try! (check-owner current-entry))))
              (if (is-expired? record)
                  ERR-NAME-EXPIRED
                  (begin
                    (map-set name-registry { name: validated-name }
                             { owner: tx-sender, data: (some validated-data), expires: (get expires record) })
                    (ok true)))))
        ERR-INVALID-DATA)
    ERR-INVALID-NAME))

;; Transfer ownership of a name
;; Transfer ownership of a name
(define-public (transfer (name (string-utf8 48)) (new-owner principal))
  (match (as-max-len? name u48)
    validated-name
      (match (map-get? name-registry { name: validated-name })
        current-entry
          (begin
            (asserts! (is-eq tx-sender (get owner current-entry)) ERR-NOT-OWNER)
            (if (is-expired? current-entry)
                ERR-NAME-EXPIRED
                (begin
                  (map-set name-registry 
                    { name: validated-name }
                    { owner: new-owner,
                      data: (get data current-entry),
                      expires: (get expires current-entry) })
                  (map-delete reverse-registry { owner: tx-sender })
                  (map-set reverse-registry 
                    { owner: new-owner } 
                    { name: validated-name })
                  (ok true))))
        ERR-NOT-FOUND)
    (err u105)))

;; ------------------------------------------------------
;; Read-Only Functions
;; ------------------------------------------------------

;; Get info for a name
(define-read-only (get-name (name (string-utf8 48)))
  (map-get? name-registry { name: name }))

;; Get owner by name
(define-read-only (get-owner (name (string-utf8 48)))
  (match (map-get? name-registry { name: name })
    record (some (get owner record))
    none))

;; Reverse lookup - get name by owner
(define-read-only (get-name-by-owner (who principal))
  (map-get? reverse-registry { owner: who }))

;; Check if name is expired
(define-read-only (is-name-expired (name (string-utf8 48)))
  (match (map-get? name-registry { name: name })
    record (is-expired? record)
    true))
