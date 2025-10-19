# Elderly Care Service Coordination Platform Contract

A decentralized smart contract platform built on Stacks blockchain for managing elderly care services. This system enables caregivers to offer services, elderly clients to book appointments, and emergency contacts to facilitate payments in a secure and transparent manner.

## Overview

This smart contract provides a complete solution for coordinating elderly care services including provider registration, appointment scheduling, secure payments, and service reviews. All operations are recorded on-chain, ensuring transparency and trust between all parties involved.

## Features

### Core Functionality

- **Caregiver Registration**: Professional caregivers can register with their credentials, specialties, and hourly rates
- **Senior Client Profiles**: Elderly clients can create profiles with medical history and emergency contact information
- **Appointment Scheduling**: Book care appointments with specific caregivers for various service types
- **Secure Payments**: Process payments directly to caregivers with on-chain verification
- **Emergency Payment Processing**: Designated emergency contacts can make payments on behalf of seniors
- **Service Reviews**: Clients can rate and review completed services
- **Caregiver Verification**: Platform administrators can verify caregiver credentials

### Service Categories

The platform supports six types of care services:

1. Medical Care Service
2. Companionship Service
3. Housekeeping Service
4. Meal Preparation Service
5. Transportation Service
6. Personal Care Service

### Appointment Lifecycle

Appointments progress through four status stages:

1. Scheduled
2. In Progress
3. Completed
4. Cancelled

## Smart Contract Architecture

### Data Structures

**Caregiver Registry**: Stores professional information including name, specialties, rates, ratings, and verification status

**Senior Client Registry**: Contains client information including emergency contacts, medical history, and service preferences

**Care Appointment Registry**: Manages all appointment details including participants, service type, timing, cost, and status

**Payment Transaction Registry**: Records all payment transactions with timestamps and processing status

**Service Feedback Registry**: Stores reviews and ratings for completed services

### Key Maps

- `caregiver-registry`: Caregiver professional profiles
- `senior-client-registry`: Senior client information
- `care-appointment-registry`: Appointment records
- `payment-transaction-registry`: Payment transactions
- `service-feedback-registry`: Service reviews
- `senior-emergency-contacts`: Emergency contact references
- `appointment-payment-tracker`: Payment status tracking

## Public Functions

### Caregiver Functions

**register-caregiver-profile**
```clarity
(register-caregiver-profile (professional-name (string-ascii 100)) 
                           (service-specialties (list 10 uint)) 
                           (rate-per-hour uint))
```
Registers a new caregiver with professional details and service offerings.

**modify-caregiver-rate**
```clarity
(modify-caregiver-rate (updated-rate uint))
```
Updates the caregiver's hourly rate.

**modify-appointment-status**
```clarity
(modify-appointment-status (appointment-id uint) (updated-status uint))
```
Updates appointment status throughout the service lifecycle.

### Senior Client Functions

**register-senior-profile**
```clarity
(register-senior-profile (client-name (string-ascii 100))
                        (emergency-contact-address principal)
                        (medical-history-notes (string-ascii 500))
                        (preferred-service-types (list 10 uint)))
```
Registers a senior client with medical history and emergency contact.

**modify-emergency-contact**
```clarity
(modify-emergency-contact (updated-contact principal))
```
Updates the designated emergency contact.

**create-care-appointment**
```clarity
(create-care-appointment (caregiver-address principal)
                        (requested-service-type uint)
                        (appointment-scheduled-time uint)
                        (service-duration-hours uint)
                        (client-special-notes (string-ascii 200)))
```
Creates a new care appointment with specified details.

**cancel-care-appointment**
```clarity
(cancel-care-appointment (appointment-id uint))
```
Cancels a scheduled appointment if eligible.

**execute-appointment-payment**
```clarity
(execute-appointment-payment (appointment-id uint))
```
Processes payment for a completed appointment.

**submit-service-feedback**
```clarity
(submit-service-feedback (appointment-id uint)
                        (service-rating uint)
                        (feedback-text (string-ascii 300)))
```
Submits a review and rating after service completion.

### Emergency Contact Functions

**execute-emergency-payment**
```clarity
(execute-emergency-payment (appointment-id uint) (senior-address principal))
```
Allows emergency contacts to process payments on behalf of seniors.

### Administrator Functions

**certify-caregiver-credentials**
```clarity
(certify-caregiver-credentials (caregiver-address principal))
```
Verifies caregiver credentials (administrator only).

## Read-Only Functions

- `fetch-caregiver-profile`: Retrieve caregiver information
- `fetch-senior-profile`: Retrieve senior client information
- `fetch-appointment-information`: Get appointment details
- `fetch-payment-record`: View payment transaction details
- `fetch-service-feedback`: Access service reviews
- `fetch-appointment-payment-status`: Check payment status for appointments
- `fetch-emergency-contact`: Get emergency contact information
- `fetch-platform-statistics`: View overall platform metrics

## Validation Rules

### Input Constraints

- Name length: 1-100 characters
- Hourly rate: 1-10,000 STX
- Service duration: 1-24 hours
- Rating scale: 1-5
- Medical notes: Maximum 500 characters
- Special notes: Maximum 200 characters
- Feedback text: 1-300 characters

### Business Rules

- Appointments can only be scheduled for future times
- Only scheduled appointments can be cancelled
- Reviews can only be submitted for completed services
- Emergency contacts cannot be the same as the senior client
- Payments cannot be processed twice for the same appointment

## Error Codes

- `ERR-UNAUTHORIZED-ACCESS (100)`: Caller lacks required permissions
- `ERR-INVALID-CARE-PROVIDER (101)`: Caregiver not found or invalid
- `ERR-INVALID-SERVICE-TYPE (102)`: Service type not recognized
- `ERR-APPOINTMENT-NOT-FOUND (103)`: Appointment does not exist
- `ERR-APPOINTMENT-ALREADY-EXISTS (104)`: Appointment ID conflict
- `ERR-INSUFFICIENT-FUNDS (105)`: Inadequate balance for payment
- `ERR-INVALID-TIMESTAMP (106)`: Invalid appointment time
- `ERR-APPOINTMENT-CANNOT-BE-CANCELLED (107)`: Cancellation not allowed
- `ERR-INVALID-RATING (108)`: Rating outside valid range
- `ERR-PAYMENT-ALREADY-PROCESSED (109)`: Duplicate payment attempt
- `ERR-SERVICE-NOT-COMPLETED (110)`: Service not finished
- `ERR-INVALID-INPUT (111)`: Invalid input parameters
- `ERR-INVALID-NAME (112)`: Name format validation failed
- `ERR-INVALID-RATE (113)`: Rate outside acceptable range
- `ERR-INVALID-DURATION (114)`: Duration outside valid limits

## Usage Examples

### Registering as a Caregiver

```clarity
(contract-call? .elderly-care-platform register-caregiver-profile 
    "Jane Smith RN" 
    (list u1 u6) 
    u50)
```

### Creating an Appointment

```clarity
(contract-call? .elderly-care-platform create-care-appointment 
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u1
    u1500
    u3
    "Please bring blood pressure monitor")
```

### Processing Payment

```clarity
(contract-call? .elderly-care-platform execute-appointment-payment u1)
```

### Submitting a Review

```clarity
(contract-call? .elderly-care-platform submit-service-feedback 
    u1 
    u5 
    "Excellent care provided. Very professional and attentive.")
```