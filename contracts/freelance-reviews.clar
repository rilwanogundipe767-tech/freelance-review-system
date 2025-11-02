;; Blockchain Freelance Review System
;; A decentralized reputation platform for freelancers and employers

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-rating (err u104))
(define-constant err-engagement-not-complete (err u105))
(define-constant err-already-reviewed (err u106))
(define-constant err-invalid-status (err u107))
(define-constant err-not-participant (err u108))
(define-constant err-already-accepted (err u109))
(define-constant err-invalid-engagement (err u110))
(define-constant err-self-engagement (err u111))
(define-constant err-name-too-long (err u112))
(define-constant err-description-too-long (err u113))
(define-constant err-feedback-too-long (err u114))

(define-constant max-name-length u100)
(define-constant max-description-length u500)
(define-constant max-feedback-length u1000)
(define-constant min-rating u1)
(define-constant max-rating u5)

;; Data Variables
(define-data-var engagement-nonce uint u0)
(define-data-var review-nonce uint u0)

;; Data Maps

;; User profiles storing reputation data
(define-map users
  principal
  {
    display-name: (string-ascii 100),
    total-engagements: uint,
    total-rating-points: uint,
    dispute-flags: uint,
    registered-at: uint
  }
)

;; Work engagements between parties
(define-map engagements
  uint
  {
    engagement-id: uint,
    employer: principal,
    freelancer: (optional principal),
    description: (string-utf8 500),
    status: (string-ascii 20),
    employer-completed: bool,
    freelancer-completed: bool,
    created-at: uint,
    accepted-at: (optional uint),
    completed-at: (optional uint)
  }
)

;; Reviews submitted for completed engagements
(define-map reviews
  { engagement-id: uint, reviewer: principal }
  {
    review-id: uint,
    reviewee: principal,
    rating: uint,
    feedback: (string-utf8 1000),
    created-at: uint,
    flag-count: uint
  }
)

;; Track who has flagged which review
(define-map review-flags
  { review-id: uint, flagger: principal }
  bool
)

;; Engagement participants for quick lookup
(define-map engagement-participants
  { engagement-id: uint, participant: principal }
  bool
)

;; Private Functions

;; Validate string length
(define-private (is-valid-length (text (string-utf8 1000)) (max-len uint))
  (<= (len text) max-len)
)

;; Check if user is registered
(define-private (is-user-registered (user principal))
  (is-some (map-get? users user))
)

;; Check if engagement exists
(define-private (engagement-exists (engagement-id uint))
  (is-some (map-get? engagements engagement-id))
)

;; Check if user is participant in engagement
(define-private (is-participant (engagement-id uint) (user principal))
  (default-to false (map-get? engagement-participants { engagement-id: engagement-id, participant: user }))
)

;; Get current block height
(define-private (current-block)
  stacks-block-height
)

;; Increment engagement nonce
(define-private (increment-engagement-nonce)
  (let ((current (var-get engagement-nonce)))
    (var-set engagement-nonce (+ current u1))
    current
  )
)

;; Increment review nonce
(define-private (increment-review-nonce)
  (let ((current (var-get review-nonce)))
    (var-set review-nonce (+ current u1))
    current
  )
)

;; Update user rating after review
(define-private (update-user-rating (user principal) (rating uint))
  (match (map-get? users user)
    user-data
    (begin
      (map-set users user
        (merge user-data {
          total-rating-points: (+ (get total-rating-points user-data) rating)
        })
      )
      true
    )
    false
  )
)

;; Increment user engagement count
(define-private (increment-user-engagements (user principal))
  (match (map-get? users user)
    user-data
    (begin
      (map-set users user
        (merge user-data {
          total-engagements: (+ (get total-engagements user-data) u1)
        })
      )
      true
    )
    false
  )
)

;; Public Functions

;; Register a new user profile
(define-public (register-user (display-name (string-ascii 100)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (not (is-user-registered caller)) err-already-exists)
    (asserts! (<= (len display-name) max-name-length) err-name-too-long)
    (ok (map-set users caller {
      display-name: display-name,
      total-engagements: u0,
      total-rating-points: u0,
      dispute-flags: u0,
      registered-at: (current-block)
    }))
  )
)

;; Create a new work engagement
(define-public (create-engagement (freelancer principal) (description (string-utf8 500)))
  (let
    (
      (caller tx-sender)
      (new-id (increment-engagement-nonce))
    )
    (asserts! (is-user-registered caller) err-not-found)
    (asserts! (is-user-registered freelancer) err-not-found)
    (asserts! (not (is-eq caller freelancer)) err-self-engagement)
    (asserts! (<= (len description) max-description-length) err-description-too-long)
    (map-set engagements new-id {
      engagement-id: new-id,
      employer: caller,
      freelancer: (some freelancer),
      description: description,
      status: "pending",
      employer-completed: false,
      freelancer-completed: false,
      created-at: (current-block),
      accepted-at: none,
      completed-at: none
    })
    (map-set engagement-participants { engagement-id: new-id, participant: caller } true)
    (map-set engagement-participants { engagement-id: new-id, participant: freelancer } true)
    (ok new-id)
  )
)

;; Freelancer accepts an engagement
(define-public (accept-engagement (engagement-id uint))
  (let
    (
      (caller tx-sender)
      (engagement (unwrap! (map-get? engagements engagement-id) err-not-found))
    )
    (asserts! (is-eq (unwrap! (get freelancer engagement) err-invalid-engagement) caller) err-unauthorized)
    (asserts! (is-eq (get status engagement) "pending") err-already-accepted)
    (ok (map-set engagements engagement-id
      (merge engagement {
        status: "active",
        accepted-at: (some (current-block))
      })
    ))
  )
)

;; Mark engagement as complete by one party
(define-public (mark-complete (engagement-id uint))
  (let
    (
      (caller tx-sender)
      (engagement (unwrap! (map-get? engagements engagement-id) err-not-found))
      (is-employer (is-eq caller (get employer engagement)))
      (is-freelancer (is-eq (some caller) (get freelancer engagement)))
    )
    (asserts! (is-participant engagement-id caller) err-not-participant)
    (asserts! (is-eq (get status engagement) "active") err-invalid-status)
    (if is-employer
      (begin
        (map-set engagements engagement-id (merge engagement { employer-completed: true }))
        (if (get freelancer-completed engagement)
          (begin
            (map-set engagements engagement-id
              (merge engagement {
                employer-completed: true,
                status: "completed",
                completed-at: (some (current-block))
              })
            )
            (increment-user-engagements (get employer engagement))
            (increment-user-engagements (unwrap! (get freelancer engagement) err-invalid-engagement))
            (ok true)
          )
          (ok true)
        )
      )
      (if is-freelancer
        (begin
          (map-set engagements engagement-id (merge engagement { freelancer-completed: true }))
          (if (get employer-completed engagement)
            (begin
              (map-set engagements engagement-id
                (merge engagement {
                  freelancer-completed: true,
                  status: "completed",
                  completed-at: (some (current-block))
                })
              )
              (increment-user-engagements (get employer engagement))
              (increment-user-engagements (unwrap! (get freelancer engagement) err-invalid-engagement))
              (ok true)
            )
            (ok true)
          )
        )
        err-not-participant
      )
    )
  )
)

;; Submit a review for completed engagement
(define-public (submit-review (engagement-id uint) (rating uint) (feedback (string-utf8 1000)))
  (let
    (
      (caller tx-sender)
      (engagement (unwrap! (map-get? engagements engagement-id) err-not-found))
      (is-employer (is-eq caller (get employer engagement)))
      (reviewee (if is-employer
                  (unwrap! (get freelancer engagement) err-invalid-engagement)
                  (get employer engagement)))
      (new-review-id (increment-review-nonce))
    )
    (asserts! (is-participant engagement-id caller) err-not-participant)
    (asserts! (is-eq (get status engagement) "completed") err-engagement-not-complete)
    (asserts! (and (>= rating min-rating) (<= rating max-rating)) err-invalid-rating)
    (asserts! (<= (len feedback) max-feedback-length) err-feedback-too-long)
    (asserts! (is-none (map-get? reviews { engagement-id: engagement-id, reviewer: caller })) err-already-reviewed)
    (map-set reviews { engagement-id: engagement-id, reviewer: caller }
      {
        review-id: new-review-id,
        reviewee: reviewee,
        rating: rating,
        feedback: feedback,
        created-at: (current-block),
        flag-count: u0
      }
    )
    (update-user-rating reviewee rating)
    (ok new-review-id)
  )
)

;; Flag a review as problematic
(define-public (flag-review (engagement-id uint) (reviewer principal))
  (let
    (
      (caller tx-sender)
      (review (unwrap! (map-get? reviews { engagement-id: engagement-id, reviewer: reviewer }) err-not-found))
      (review-id (get review-id review))
    )
    (asserts! (is-user-registered caller) err-not-found)
    (asserts! (is-none (map-get? review-flags { review-id: review-id, flagger: caller })) err-already-exists)
    (map-set review-flags { review-id: review-id, flagger: caller } true)
    (map-set reviews { engagement-id: engagement-id, reviewer: reviewer }
      (merge review {
        flag-count: (+ (get flag-count review) u1)
      })
    )
    (match (map-get? users (get reviewee review))
      user-data
      (begin
        (map-set users (get reviewee review)
          (merge user-data {
            dispute-flags: (+ (get dispute-flags user-data) u1)
          })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Read-Only Functions

;; Get user profile and stats
(define-read-only (get-user-profile (user principal))
  (ok (map-get? users user))
)

;; Get engagement details
(define-read-only (get-engagement (engagement-id uint))
  (ok (map-get? engagements engagement-id))
)

;; Get review details
(define-read-only (get-review (engagement-id uint) (reviewer principal))
  (ok (map-get? reviews { engagement-id: engagement-id, reviewer: reviewer }))
)

;; Check if engagement is fully completed by both parties
(define-read-only (is-engagement-complete (engagement-id uint))
  (match (map-get? engagements engagement-id)
    engagement
    (ok (is-eq (get status engagement) "completed"))
    err-not-found
  )
)

;; Calculate average rating for a user
(define-read-only (calculate-average-rating (user principal))
  (match (map-get? users user)
    user-data
    (let
      (
        (total-engagements (get total-engagements user-data))
        (total-points (get total-rating-points user-data))
      )
      (if (> total-engagements u0)
        (ok (/ total-points total-engagements))
        (ok u0)
      )
    )
    err-not-found
  )
)

;; Get total number of engagements
(define-read-only (get-total-engagements)
  (ok (var-get engagement-nonce))
)

;; Get total number of reviews
(define-read-only (get-total-reviews)
  (ok (var-get review-nonce))
)

;; Check if user has reviewed an engagement
(define-read-only (has-reviewed (engagement-id uint) (reviewer principal))
  (ok (is-some (map-get? reviews { engagement-id: engagement-id, reviewer: reviewer })))
)

;; Check if user has flagged a review
(define-read-only (has-flagged-review (review-id uint) (flagger principal))
  (ok (default-to false (map-get? review-flags { review-id: review-id, flagger: flagger })))
)

;; title: freelance-reviews
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

