;; title: golf_club_membership_management
;; version: 1.0.0
;; summary: Smart contract for Golf Club Membership Management

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-MEMBERSHIP u400)
(define-constant ERR-ALREADY-MEMBER u409)
(define-constant CONTRACT-OWNER tx-sender)

(define-data-var total-members uint u0)
(define-data-var membership-fee uint u100000000)

(define-map members
  { member-id: principal }
  { membership-type: (string-ascii 20), join-date: uint, status: (string-ascii 10), handicap: int }
)

(define-map membership-payments
  { member-id: principal }
  { last-payment: uint, payment-amount: uint, next-renewal: uint }
)

(define-map course-bookings
  { booking-id: uint }
  { member-id: principal, booking-date: uint, course-name: (string-ascii 50), status: (string-ascii 10) }
)

(define-data-var next-booking-id uint u1)

(define-public (register-member (membership-type (string-ascii 20)) (handicap int))
  (let (
    (existing (map-get? members { member-id: tx-sender }))
  )
    (if (is-some existing)
      (err ERR-ALREADY-MEMBER)
      (begin
        (map-set members
          { member-id: tx-sender }
          { membership-type: membership-type, join-date: burn-block-height, status: "active", handicap: handicap }
        )
        (var-set total-members (+ (var-get total-members) u1))
        (map-set membership-payments
          { member-id: tx-sender }
          { last-payment: burn-block-height, payment-amount: (var-get membership-fee), next-renewal: (+ burn-block-height u52560) }
        )
        (ok "Member registered successfully")
      )
    )
  )
)

(define-public (renew-membership (member principal))
  (let (
    (member-data (map-get? members { member-id: member }))
    (payment-data (map-get? membership-payments { member-id: member }))
  )
    (if (is-none member-data)
      (err ERR-NOT-FOUND)
      (begin
        (map-set membership-payments
          { member-id: member }
          { last-payment: burn-block-height, payment-amount: (var-get membership-fee), next-renewal: (+ burn-block-height u52560) }
        )
        (ok "Membership renewed")
      )
    )
  )
)

(define-public (book-course (course-name (string-ascii 50)) (booking-date uint))
  (let (
    (member-data (map-get? members { member-id: tx-sender }))
    (booking-id (var-get next-booking-id))
  )
    (if (is-none member-data)
      (err ERR-NOT-FOUND)
      (begin
        (map-set course-bookings
          { booking-id: booking-id }
          { member-id: tx-sender, booking-date: booking-date, course-name: course-name, status: "confirmed" }
        )
        (var-set next-booking-id (+ booking-id u1))
        (ok booking-id)
      )
    )
  )
)

(define-public (update-handicap (new-handicap int))
  (let (
    (member-data (unwrap! (map-get? members { member-id: tx-sender }) (err ERR-NOT-FOUND)))
  )
    (map-set members
      { member-id: tx-sender }
      { membership-type: (get membership-type member-data), join-date: (get join-date member-data), status: (get status member-data), handicap: new-handicap }
    )
    (ok "Handicap updated")
  )
)

(define-public (cancel-booking (booking-id uint))
  (let (
    (booking-data (unwrap! (map-get? course-bookings { booking-id: booking-id }) (err ERR-NOT-FOUND)))
  )
    (if (not (is-eq tx-sender (get member-id booking-data)))
      (err ERR-UNAUTHORIZED)
      (begin
        (map-set course-bookings
          { booking-id: booking-id }
          { member-id: (get member-id booking-data), booking-date: (get booking-date booking-data), course-name: (get course-name booking-data), status: "cancelled" }
        )
        (ok "Booking cancelled")
      )
    )
  )
)

(define-read-only (get-member-info (member principal))
  (map-get? members { member-id: member })
)

(define-read-only (get-membership-status (member principal))
  (let (
    (member-data (unwrap! (map-get? members { member-id: member }) (err ERR-NOT-FOUND)))
    (payment-data (unwrap! (map-get? membership-payments { member-id: member }) (err ERR-NOT-FOUND)))
  )
    (ok { status: (get status member-data), next-renewal: (get next-renewal payment-data) })
  )
)

(define-read-only (get-booking-details (booking-id uint))
  (map-get? course-bookings { booking-id: booking-id })
)

(define-read-only (get-total-members)
  (var-get total-members)
)
