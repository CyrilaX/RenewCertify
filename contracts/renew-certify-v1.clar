;;; renew-certify-v1.clar
;;; A system for certified refurbishers to issue NFT-based certificates for repaired goods.
;;; This builds trust in the secondary market.

;;; --- Constants ---
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-REFURBISHER-NOT-CERTIFIED (err u101))
(define-constant ERR-REFURBISHER-ALREADY-CERTIFIED (err u102))
(define-constant ERR-CERTIFICATE-NOT-FOUND (err u103))
(define-constant ERR-SENDER-IS-NOT-OWNER (err u104))
(define-constant ERR-INVALID-TOKEN-ID (err u105))

;;; --- Data Variables and Maps ---

;; Counter for certificate IDs (NFT token IDs)
(define-data-var last-token-id uint u0)

;; Whitelist of certified refurbisher principals
(define-map certified-refurbishers principal bool)

;; The official name of the NFT collection
(define-non-fungible-token renew-certificate uint)

;; Maps certificate ID (token-id) to its data
(define-map certificate-data uint {
    product-serial: (string-ascii 64),
    refurbisher: principal,
    refurbish-date-iso: (string-ascii 10),
    metadata-url: (string-ascii 256)
})

;;; --- Private Functions ---

;; Helper function to validate token exists
(define-private (is-valid-token (token-id uint))
    (is-some (nft-get-owner? renew-certificate token-id))
)

;;; --- Contract Admin Functions ---

;; Add a new principal to the certified refurbisher list
(define-public (add-certified-refurbisher (who principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? certified-refurbishers who)) ERR-REFURBISHER-ALREADY-CERTIFIED)
        (ok (map-set certified-refurbishers who true))
    )
)

;; Remove a principal from the certified refurbisher list
(define-public (remove-certified-refurbisher (who principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (map-get? certified-refurbishers who)) ERR-REFURBISHER-NOT-CERTIFIED)
        (ok (map-delete certified-refurbishers who))
    )
)

;;; --- Core Public Functions ---

;; Issues a new refurbishment certificate NFT. Only a certified refurbisher can call this.
(define-public (issue-certificate 
    (owner principal) 
    (product-serial (string-ascii 64)) 
    (refurbish-date-iso (string-ascii 10)) 
    (metadata-url (string-ascii 256)))
    (let ((token-id (+ (var-get last-token-id) u1)))
        (asserts! (default-to false (map-get? certified-refurbishers tx-sender)) ERR-REFURBISHER-NOT-CERTIFIED)
        (try! (nft-mint? renew-certificate token-id owner))
        (map-set certificate-data token-id {
            product-serial: product-serial,
            refurbisher: tx-sender,
            refurbish-date-iso: refurbish-date-iso,
            metadata-url: metadata-url
        })
        (var-set last-token-id token-id)
        (print {
            type: "certificate_issued",
            certificate-id: token-id,
            product-serial: product-serial,
            owner: owner,
            refurbisher: tx-sender
        })
        (ok token-id)
    )
)

;; Transfers a certificate to a new owner, e.g., when the refurbished product is sold.
(define-public (transfer (token-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-token token-id) ERR-CERTIFICATE-NOT-FOUND)
        (let ((current-owner (unwrap! (nft-get-owner? renew-certificate token-id) ERR-CERTIFICATE-NOT-FOUND)))
            (asserts! (is-eq sender current-owner) ERR-SENDER-IS-NOT-OWNER)
            (try! (nft-transfer? renew-certificate token-id sender recipient))
            (print {
                type: "certificate_transfer",
                certificate-id: token-id,
                from: sender,
                to: recipient
            })
            (ok true)
        )
    )
)

;;; --- Read-Only Functions ---

;; Get the last token ID issued
(define-read-only (get-last-token-id)
    (ok (var-get last-token-id))
)

;; Get the metadata URL for a specific certificate
(define-read-only (get-token-uri (token-id uint))
    (match (map-get? certificate-data token-id)
        cert-data (ok (some (get metadata-url cert-data)))
        (ok none)
    )
)

;; Get the owner of a specific certificate
(define-read-only (get-owner (token-id uint))
    (ok (nft-get-owner? renew-certificate token-id))
)

;; Get the full data for a specific certificate
(define-read-only (get-certificate-details (token-id uint))
    (map-get? certificate-data token-id)
)

;; Check if a principal is a certified refurbisher
(define-read-only (is-certified (who principal))
    (default-to false (map-get? certified-refurbishers who))
)

;; Get the refurbisher who issued a specific certificate
(define-read-only (get-certificate-refurbisher (token-id uint))
    (match (map-get? certificate-data token-id)
        cert-data (some (get refurbisher cert-data))
        none
    )
)

;; Get the product serial for a specific certificate
(define-read-only (get-certificate-serial (token-id uint))
    (match (map-get? certificate-data token-id)
        cert-data (some (get product-serial cert-data))
        none
    )
)