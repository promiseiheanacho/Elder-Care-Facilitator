;; Elderly Care Service Coordination Platform Smart Contract
;; A decentralized platform for managing elderly care services including provider registration,
;; appointment scheduling, secure payments, and service reviews. Enables caregivers to offer
;; services, elderly clients to book appointments, and emergency contacts to facilitate payments.

;; Error constants
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-CARE-PROVIDER (err u101))
(define-constant ERR-INVALID-SERVICE-TYPE (err u102))
(define-constant ERR-APPOINTMENT-NOT-FOUND (err u103))
(define-constant ERR-APPOINTMENT-ALREADY-EXISTS (err u104))
(define-constant ERR-INSUFFICIENT-FUNDS (err u105))
(define-constant ERR-INVALID-TIMESTAMP (err u106))
(define-constant ERR-APPOINTMENT-CANNOT-BE-CANCELLED (err u107))
(define-constant ERR-INVALID-RATING (err u108))
(define-constant ERR-PAYMENT-ALREADY-PROCESSED (err u109))
(define-constant ERR-SERVICE-NOT-COMPLETED (err u110))
(define-constant ERR-INVALID-INPUT (err u111))
(define-constant ERR-INVALID-NAME (err u112))
(define-constant ERR-INVALID-RATE (err u113))
(define-constant ERR-INVALID-DURATION (err u114))

;; Contract administrator
(define-constant contract-administrator tx-sender)

;; Service category identifiers
(define-constant medical-care-service u1)
(define-constant companionship-service u2)
(define-constant housekeeping-service u3)
(define-constant meal-preparation-service u4)
(define-constant transportation-service u5)
(define-constant personal-care-service u6)

;; Appointment lifecycle status identifiers
(define-constant appointment-status-scheduled u1)
(define-constant appointment-status-in-progress u2)
(define-constant appointment-status-completed u3)
(define-constant appointment-status-cancelled u4)

;; Input validation boundaries
(define-constant minimum-hourly-rate u1)
(define-constant maximum-hourly-rate u10000)
(define-constant minimum-service-duration u1)
(define-constant maximum-service-duration u24)
(define-constant minimum-name-length u1)
(define-constant maximum-name-length u100)

;; Care provider registry with detailed professional information
(define-map caregiver-registry
    { caregiver-address: principal }
    {
        professional-name: (string-ascii 100),
        service-specialties: (list 10 uint),
        rate-per-hour: uint,
        average-rating: uint,
        review-count: uint,
        verification-status: bool,
        registration-timestamp: uint
    }
)

;; Elderly client information with medical and contact details
(define-map senior-client-registry
    { senior-address: principal }
    {
        client-name: (string-ascii 100),
        emergency-contact-address: principal,
        medical-history-notes: (string-ascii 500),
        preferred-service-types: (list 10 uint),
        registration-timestamp: uint
    }
)

;; Scheduled care appointments with comprehensive details
(define-map care-appointment-registry
    { appointment-identifier: uint }
    {
        senior-client-address: principal,
        caregiver-address: principal,
        requested-service-type: uint,
        appointment-scheduled-time: uint,
        service-duration-hours: uint,
        appointment-total-cost: uint,
        current-appointment-status: uint,
        client-special-notes: (string-ascii 200),
        creation-timestamp: uint
    }
)

;; Payment transaction records for appointments
(define-map payment-transaction-registry
    { transaction-identifier: uint }
    {
        related-appointment-id: uint,
        payment-sender: principal,
        payment-amount: uint,
        transaction-timestamp: uint,
        processing-status: bool
    }
)

;; Service quality reviews and feedback
(define-map service-feedback-registry
    { feedback-identifier: uint }
    {
        reviewed-appointment-id: uint,
        review-author: principal,
        reviewed-caregiver: principal,
        service-rating: uint,
        feedback-text: (string-ascii 300),
        submission-timestamp: uint
    }
)

;; Unique identifier counters
(define-data-var appointment-id-counter uint u1)
(define-data-var payment-id-counter uint u1)
(define-data-var review-id-counter uint u1)

;; Emergency contact reference map for quick access
(define-map senior-emergency-contacts
    { senior-address: principal }
    { designated-contact: principal }
)

;; Caregiver scheduling availability tracking
(define-map caregiver-schedule-availability
    { caregiver-address: principal, schedule-date: uint }
    { time-slots-available: (list 24 bool) }
)

;; Payment processing tracker to prevent duplicate payments
(define-map appointment-payment-tracker
    { appointment-identifier: uint }
    { associated-payment-id: uint, payment-completed: bool }
)

;; Validates service type against predefined categories
(define-private (validate-service-category (service-type uint))
    (or 
        (is-eq service-type medical-care-service)
        (or (is-eq service-type companionship-service)
            (or (is-eq service-type housekeeping-service)
                (or (is-eq service-type meal-preparation-service)
                    (or (is-eq service-type transportation-service)
                        (is-eq service-type personal-care-service))))))
)

;; Validates rating is within acceptable 1-5 scale
(define-private (validate-rating-value (rating-value uint))
    (and (>= rating-value u1) (<= rating-value u5))
)

;; Ensures timestamp is scheduled for future time
(define-private (validate-future-time (timestamp-value uint))
    (> timestamp-value block-height)
)

;; Validates name meets length requirements
(define-private (validate-name-format (name-string (string-ascii 100)))
    (and (>= (len name-string) minimum-name-length) (<= (len name-string) maximum-name-length))
)

;; Validates hourly rate is within acceptable range
(define-private (validate-hourly-rate (rate-amount uint))
    (and (>= rate-amount minimum-hourly-rate) (<= rate-amount maximum-hourly-rate))
)

;; Validates service duration is within limits
(define-private (validate-service-duration (duration-hours uint))
    (and (>= duration-hours minimum-service-duration) (<= duration-hours maximum-service-duration))
)

;; Validates appointment ID exists in system
(define-private (validate-appointment-exists (appointment-id uint))
    (and (>= appointment-id u1) (< appointment-id (var-get appointment-id-counter)))
)

;; Validates caregiver is registered in system
(define-private (validate-registered-caregiver (caregiver-address principal))
    (is-some (map-get? caregiver-registry { caregiver-address: caregiver-address }))
)

;; Validates senior client is registered in system
(define-private (validate-registered-senior (senior-address principal))
    (is-some (map-get? senior-client-registry { senior-address: senior-address }))
)

;; Validates medical conditions text length
(define-private (validate-medical-notes (conditions-text (string-ascii 500)))
    (<= (len conditions-text) u500)
)

;; Validates special instructions text length
(define-private (validate-special-notes (instructions-text (string-ascii 200)))
    (<= (len instructions-text) u200)
)

;; Validates review feedback text length
(define-private (validate-feedback-text (review-text (string-ascii 300)))
    (and (>= (len review-text) u1) (<= (len review-text) u300))
)

;; Helper function to validate each specialty in list
(define-private (validate-each-specialty (specialty-type uint) (accumulator bool))
    (and accumulator (validate-service-category specialty-type))
)

;; Registers new caregiver with professional details
(define-public (register-caregiver-profile 
    (professional-name (string-ascii 100))
    (service-specialties (list 10 uint))
    (rate-per-hour uint))
    (let 
        ((caregiver-address tx-sender))
        ;; Validate all input parameters
        (asserts! (validate-name-format professional-name) ERR-INVALID-NAME)
        (asserts! (validate-hourly-rate rate-per-hour) ERR-INVALID-RATE)
        (asserts! (fold validate-each-specialty service-specialties true) ERR-INVALID-SERVICE-TYPE)
        
        ;; Create caregiver profile entry
        (map-set caregiver-registry
            { caregiver-address: caregiver-address }
            {
                professional-name: professional-name,
                service-specialties: service-specialties,
                rate-per-hour: rate-per-hour,
                average-rating: u0,
                review-count: u0,
                verification-status: false,
                registration-timestamp: block-height
            }
        )
        (ok caregiver-address)
    )
)

;; Updates caregiver's hourly rate
(define-public (modify-caregiver-rate (updated-rate uint))
    (let 
        ((caregiver-address tx-sender)
         (caregiver-data (unwrap! (map-get? caregiver-registry { caregiver-address: caregiver-address }) ERR-INVALID-CARE-PROVIDER)))
        
        ;; Validate new rate amount
        (asserts! (validate-hourly-rate updated-rate) ERR-INVALID-RATE)
        
        (map-set caregiver-registry
            { caregiver-address: caregiver-address }
            (merge caregiver-data { rate-per-hour: updated-rate })
        )
        (ok true)
    )
)

;; Verifies caregiver credentials (administrator only)
(define-public (certify-caregiver-credentials (caregiver-address principal))
    (let 
        ((caregiver-data (unwrap! (map-get? caregiver-registry { caregiver-address: caregiver-address }) ERR-INVALID-CARE-PROVIDER)))
        
        ;; Verify administrator privileges and caregiver existence
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-registered-caregiver caregiver-address) ERR-INVALID-CARE-PROVIDER)
        
        (map-set caregiver-registry
            { caregiver-address: caregiver-address }
            (merge caregiver-data { verification-status: true })
        )
        (ok true)
    )
)

;; Registers elderly client with medical and contact information
(define-public (register-senior-profile
    (client-name (string-ascii 100))
    (emergency-contact-address principal)
    (medical-history-notes (string-ascii 500))
    (preferred-service-types (list 10 uint)))
    (let 
        ((senior-address tx-sender))
        ;; Validate all registration parameters
        (asserts! (validate-name-format client-name) ERR-INVALID-NAME)
        (asserts! (not (is-eq emergency-contact-address tx-sender)) ERR-INVALID-INPUT)
        (asserts! (validate-medical-notes medical-history-notes) ERR-INVALID-INPUT)
        (asserts! (fold validate-each-specialty preferred-service-types true) ERR-INVALID-SERVICE-TYPE)
        
        ;; Create senior client profile
        (map-set senior-client-registry
            { senior-address: senior-address }
            {
                client-name: client-name,
                emergency-contact-address: emergency-contact-address,
                medical-history-notes: medical-history-notes,
                preferred-service-types: preferred-service-types,
                registration-timestamp: block-height
            }
        )
        
        ;; Create emergency contact reference
        (map-set senior-emergency-contacts
            { senior-address: senior-address }
            { designated-contact: emergency-contact-address }
        )
        (ok senior-address)
    )
)

;; Updates emergency contact for senior client
(define-public (modify-emergency-contact (updated-contact principal))
    (let 
        ((senior-address tx-sender)
         (senior-data (unwrap! (map-get? senior-client-registry { senior-address: senior-address }) ERR-UNAUTHORIZED-ACCESS)))
        
        ;; Validate new contact is different from client
        (asserts! (not (is-eq updated-contact tx-sender)) ERR-INVALID-INPUT)
        
        (map-set senior-client-registry
            { senior-address: senior-address }
            (merge senior-data { emergency-contact-address: updated-contact })
        )
        
        (map-set senior-emergency-contacts
            { senior-address: senior-address }
            { designated-contact: updated-contact }
        )
        (ok true)
    )
)

;; Creates new care appointment with specified details
(define-public (create-care-appointment
    (caregiver-address principal)
    (requested-service-type uint)
    (appointment-scheduled-time uint)
    (service-duration-hours uint)
    (client-special-notes (string-ascii 200)))
    (let 
        ((senior-address tx-sender)
         (appointment-id (var-get appointment-id-counter))
         (caregiver-data (unwrap! (map-get? caregiver-registry { caregiver-address: caregiver-address }) ERR-INVALID-CARE-PROVIDER))
         (calculated-total-cost (* (get rate-per-hour caregiver-data) service-duration-hours)))
        
        ;; Validate all appointment parameters
        (asserts! (validate-registered-caregiver caregiver-address) ERR-INVALID-CARE-PROVIDER)
        (asserts! (validate-service-category requested-service-type) ERR-INVALID-SERVICE-TYPE)
        (asserts! (validate-future-time appointment-scheduled-time) ERR-INVALID-TIMESTAMP)
        (asserts! (validate-service-duration service-duration-hours) ERR-INVALID-DURATION)
        (asserts! (validate-special-notes client-special-notes) ERR-INVALID-INPUT)
        (asserts! (is-none (map-get? care-appointment-registry { appointment-identifier: appointment-id })) ERR-APPOINTMENT-ALREADY-EXISTS)
        
        ;; Store appointment details
        (map-set care-appointment-registry
            { appointment-identifier: appointment-id }
            {
                senior-client-address: senior-address,
                caregiver-address: caregiver-address,
                requested-service-type: requested-service-type,
                appointment-scheduled-time: appointment-scheduled-time,
                service-duration-hours: service-duration-hours,
                appointment-total-cost: calculated-total-cost,
                current-appointment-status: appointment-status-scheduled,
                client-special-notes: client-special-notes,
                creation-timestamp: block-height
            }
        )
        
        ;; Increment appointment identifier
        (var-set appointment-id-counter (+ appointment-id u1))
        (ok appointment-id)
    )
)

;; Cancels existing appointment if eligible
(define-public (cancel-care-appointment (appointment-id uint))
    (let 
        ((appointment-data (unwrap! (map-get? care-appointment-registry { appointment-identifier: appointment-id }) ERR-APPOINTMENT-NOT-FOUND)))
        
        ;; Validate appointment exists
        (asserts! (validate-appointment-exists appointment-id) ERR-APPOINTMENT-NOT-FOUND)
        
        ;; Verify caller authorization (client or caregiver)
        (asserts! (or (is-eq tx-sender (get senior-client-address appointment-data))
                     (is-eq tx-sender (get caregiver-address appointment-data))) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Verify appointment is cancellable
        (asserts! (is-eq (get current-appointment-status appointment-data) appointment-status-scheduled) ERR-APPOINTMENT-CANNOT-BE-CANCELLED)
        
        ;; Update appointment to cancelled status
        (map-set care-appointment-registry
            { appointment-identifier: appointment-id }
            (merge appointment-data { current-appointment-status: appointment-status-cancelled })
        )
        (ok true)
    )
)

;; Updates appointment status throughout lifecycle
(define-public (modify-appointment-status (appointment-id uint) (updated-status uint))
    (let 
        ((appointment-data (unwrap! (map-get? care-appointment-registry { appointment-identifier: appointment-id }) ERR-APPOINTMENT-NOT-FOUND)))
        
        ;; Validate appointment and status parameters
        (asserts! (validate-appointment-exists appointment-id) ERR-APPOINTMENT-NOT-FOUND)
        (asserts! (or (is-eq updated-status appointment-status-scheduled)
                     (or (is-eq updated-status appointment-status-in-progress)
                         (or (is-eq updated-status appointment-status-completed)
                             (is-eq updated-status appointment-status-cancelled)))) ERR-INVALID-INPUT)
        
        ;; Verify caregiver authorization
        (asserts! (is-eq tx-sender (get caregiver-address appointment-data)) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Apply status update
        (map-set care-appointment-registry
            { appointment-identifier: appointment-id }
            (merge appointment-data { current-appointment-status: updated-status })
        )
        (ok true)
    )
)

;; Processes payment for completed appointment
(define-public (execute-appointment-payment (appointment-id uint))
    (let 
        ((appointment-data (unwrap! (map-get? care-appointment-registry { appointment-identifier: appointment-id }) ERR-APPOINTMENT-NOT-FOUND))
         (transaction-id (var-get payment-id-counter))
         (payment-amount (get appointment-total-cost appointment-data)))
        
        ;; Validate appointment existence
        (asserts! (validate-appointment-exists appointment-id) ERR-APPOINTMENT-NOT-FOUND)
        
        ;; Verify client authorization
        (asserts! (is-eq tx-sender (get senior-client-address appointment-data)) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Prevent duplicate payment processing
        (asserts! (is-none (map-get? appointment-payment-tracker { appointment-identifier: appointment-id })) ERR-PAYMENT-ALREADY-PROCESSED)
        
        ;; Execute token transfer to caregiver
        (try! (stx-transfer? payment-amount tx-sender (get caregiver-address appointment-data)))
        
        ;; Record payment transaction
        (map-set payment-transaction-registry
            { transaction-identifier: transaction-id }
            {
                related-appointment-id: appointment-id,
                payment-sender: tx-sender,
                payment-amount: payment-amount,
                transaction-timestamp: block-height,
                processing-status: true
            }
        )
        
        ;; Track payment completion
        (map-set appointment-payment-tracker
            { appointment-identifier: appointment-id }
            { associated-payment-id: transaction-id, payment-completed: true }
        )
        
        ;; Increment transaction identifier
        (var-set payment-id-counter (+ transaction-id u1))
        (ok transaction-id)
    )
)

;; Allows emergency contact to process payment on behalf of senior
(define-public (execute-emergency-payment (appointment-id uint) (senior-address principal))
    (let 
        ((appointment-data (unwrap! (map-get? care-appointment-registry { appointment-identifier: appointment-id }) ERR-APPOINTMENT-NOT-FOUND))
         (emergency-contact-data (unwrap! (map-get? senior-emergency-contacts { senior-address: senior-address }) ERR-UNAUTHORIZED-ACCESS))
         (transaction-id (var-get payment-id-counter))
         (payment-amount (get appointment-total-cost appointment-data)))
        
        ;; Validate appointment and senior registration
        (asserts! (validate-appointment-exists appointment-id) ERR-APPOINTMENT-NOT-FOUND)
        (asserts! (validate-registered-senior senior-address) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Verify emergency contact authorization
        (asserts! (is-eq tx-sender (get designated-contact emergency-contact-data)) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Verify appointment belongs to specified senior
        (asserts! (is-eq (get senior-client-address appointment-data) senior-address) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Prevent duplicate payment processing
        (asserts! (is-none (map-get? appointment-payment-tracker { appointment-identifier: appointment-id })) ERR-PAYMENT-ALREADY-PROCESSED)
        
        ;; Execute payment transfer
        (try! (stx-transfer? payment-amount tx-sender (get caregiver-address appointment-data)))
        
        ;; Record payment transaction
        (map-set payment-transaction-registry
            { transaction-identifier: transaction-id }
            {
                related-appointment-id: appointment-id,
                payment-sender: tx-sender,
                payment-amount: payment-amount,
                transaction-timestamp: block-height,
                processing-status: true
            }
        )
        
        ;; Track payment completion
        (map-set appointment-payment-tracker
            { appointment-identifier: appointment-id }
            { associated-payment-id: transaction-id, payment-completed: true }
        )
        
        (var-set payment-id-counter (+ transaction-id u1))
        (ok transaction-id)
    )
)

;; Submits service review and rating after completion
(define-public (submit-service-feedback 
    (appointment-id uint)
    (service-rating uint)
    (feedback-text (string-ascii 300)))
    (let 
        ((appointment-data (unwrap! (map-get? care-appointment-registry { appointment-identifier: appointment-id }) ERR-APPOINTMENT-NOT-FOUND))
         (feedback-id (var-get review-id-counter))
         (reviewed-caregiver (get caregiver-address appointment-data)))
        
        ;; Validate all feedback parameters
        (asserts! (validate-appointment-exists appointment-id) ERR-APPOINTMENT-NOT-FOUND)
        (asserts! (validate-rating-value service-rating) ERR-INVALID-RATING)
        (asserts! (validate-feedback-text feedback-text) ERR-INVALID-INPUT)
        (asserts! (is-eq tx-sender (get senior-client-address appointment-data)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get current-appointment-status appointment-data) appointment-status-completed) ERR-SERVICE-NOT-COMPLETED)
        
        ;; Store review details
        (map-set service-feedback-registry
            { feedback-identifier: feedback-id }
            {
                reviewed-appointment-id: appointment-id,
                review-author: tx-sender,
                reviewed-caregiver: reviewed-caregiver,
                service-rating: service-rating,
                feedback-text: feedback-text,
                submission-timestamp: block-height
            }
        )
        
        ;; Update caregiver rating statistics
        (try! (recalculate-caregiver-rating reviewed-caregiver service-rating))
        
        ;; Increment feedback identifier
        (var-set review-id-counter (+ feedback-id u1))
        (ok feedback-id)
    )
)

;; Recalculates caregiver's average rating with new review
(define-private (recalculate-caregiver-rating (caregiver-address principal) (new-rating uint))
    (let 
        ((caregiver-data (unwrap! (map-get? caregiver-registry { caregiver-address: caregiver-address }) ERR-INVALID-CARE-PROVIDER))
         (existing-average (get average-rating caregiver-data))
         (existing-count (get review-count caregiver-data))
         (updated-count (+ existing-count u1))
         (calculated-average (/ (+ (* existing-average existing-count) new-rating) updated-count)))
        
        (map-set caregiver-registry
            { caregiver-address: caregiver-address }
            (merge caregiver-data 
                { 
                    average-rating: calculated-average,
                    review-count: updated-count 
                })
        )
        (ok true)
    )
)

;; Retrieves caregiver profile information
(define-read-only (fetch-caregiver-profile (caregiver-address principal))
    (map-get? caregiver-registry { caregiver-address: caregiver-address })
)

;; Retrieves senior client profile information
(define-read-only (fetch-senior-profile (senior-address principal))
    (map-get? senior-client-registry { senior-address: senior-address })
)

;; Retrieves appointment complete details
(define-read-only (fetch-appointment-information (appointment-id uint))
    (map-get? care-appointment-registry { appointment-identifier: appointment-id })
)

;; Retrieves payment transaction details
(define-read-only (fetch-payment-record (transaction-id uint))
    (map-get? payment-transaction-registry { transaction-identifier: transaction-id })
)

;; Retrieves service review details
(define-read-only (fetch-service-feedback (feedback-id uint))
    (map-get? service-feedback-registry { feedback-identifier: feedback-id })
)

;; Retrieves payment information for specific appointment
(define-read-only (fetch-appointment-payment-status (appointment-id uint))
    (map-get? appointment-payment-tracker { appointment-identifier: appointment-id })
)

;; Retrieves designated emergency contact for senior
(define-read-only (fetch-emergency-contact (senior-address principal))
    (map-get? senior-emergency-contacts { senior-address: senior-address })
)

;; Retrieves overall platform statistics
(define-read-only (fetch-platform-statistics)
    {
        total-appointments-created: (- (var-get appointment-id-counter) u1),
        total-payments-processed: (- (var-get payment-id-counter) u1),
        total-reviews-submitted: (- (var-get review-id-counter) u1),
        platform-administrator: contract-administrator
    }
)