### 1. Module Name

The name of the RTL module is `UART_RXSM`.

### 2. Module Functions

The `UART_RXSM` module is designed to function as a UART (Universal Asynchronous Receiver/Transmitter) receiver state machine. Its primary role is to decode incoming serial data (RxD) according to the UART communication protocol and convert it into parallel data that can be processed by the system. This module supports configurable parameters such as data length, number of stop bits, parity enable, and parity type. It also includes error detection capabilities for parity and framing errors. The module operates within a broader system context, interfacing with other components that require serial communication capabilities, such as microcontrollers, communication interfaces, or other digital systems requiring UART communication.

### 3. Input and Output Port Descriptions

#### Input Ports:

- `Rst`: Reset signal (active high). Resets the internal state machine and registers.
- `Clk`: Clock signal. Synchronizes the operation of the module.
- `CE_16x`: Clock enable signal, typically 16 times the baud rate. Used for sampling the RxD line at a higher frequency.
- `Len`: Data length selection (0 for 7 bits, 1 for 8 bits).
- `NumStop`: Number of stop bits (0 for one stop bit, 1 for two stop bits).
- `ParEn`: Parity enable (1 to enable parity checking).
- `Par`: Parity type selection (00 for odd, 01 for even, 10 and 11 for stick parity).
- `RxD`: Received data. Serial input data line.

#### Output Ports:

- `RD`: Received data (9 bits). The 8-bit data received plus an error bit.
- `WE_RHR`: Write enable for the receiver holding register. Indicates valid data is available.
- `RxWait`: Indicates the receiver is waiting for a start bit.
- `RxIdle`: Indicates the receiver is idle.
- `RxStart`: Indicates the receiver has detected a start bit.
- `RxShift`: Indicates the receiver is in the data shifting phase.
- `RxParity`: Indicates the receiver is checking parity.
- `RxStop`: Indicates the receiver is checking stop bits.
- `RxError`: Indicates a reception error (parity or framing).

### 4. Internal Working Principle

The `UART_RXSM` module operates based on a finite state machine (FSM) to manage the various phases of UART data reception. The FSM transitions through states such as idle, start bit detection, data bit reception (shifting), parity check, stop bit(s) verification, and error handling. The module samples the `RxD` line at a rate typically 16 times the baud rate (controlled by `CE_16x`) to accurately detect and decode the incoming bits.

- **Start Bit Detection**: The FSM looks for a falling edge on the `RxD` line to identify the start of a new data frame.
- **Data Reception (Shifting)**: Once the start bit is confirmed, the FSM shifts in the data bits (7 or 8 bits based on `Len`) into an internal shift register (`RSR`).
- **Parity Check**: If parity is enabled (`ParEn`), the FSM calculates and verifies the parity of the received bits against the expected parity (`Par`).
- **Stop Bit(s) Verification**: The FSM checks for the presence of the correct number of stop bits (`NumStop`) to validate the frame.
- **Error Handling**: If any discrepancies are found during parity check or stop bit verification, the FSM flags an error and transitions to an error state.

### 5. Implementation Logic Explanation

The provided RTL module, `UART_RXSM`, is designed to function as a UART (Universal Asynchronous Receiver/Transmitter) receiver state machine. It decodes serial data received on the `RxD` input according to the UART communication protocol. The module operates with a clock (`Clk`) and a reset signal (`Rst`). It supports configurable parameters such as data length (`Len`), number of stop bits (`NumStop`), parity enable (`ParEn`), and parity type (`Par`). The module outputs the received data (`RD`), a write enable signal for the receive holding register (`WE_RHR`), and several status signals indicating the receiver's current state.

#### Sequential Logic:

- **State Machine (`RxSM`)**: The core of the module is a finite state machine (FSM) implemented with the `RxSM` register. This FSM transitions through various states to decode the incoming UART frame, including start bit detection, data bit reception, parity bit checking, stop bit verification, and error handling. The state transitions are triggered by the clock edges and are dependent on the received data and the configuration settings.

- **Bit Counter (`BCnt`)**: A 4-bit counter used to track the reception of bits within a UART frame. It is reset at the beginning of a frame reception and increments with each clock cycle or at specific intervals, depending on the state of the FSM.

- **Receive Shift Register (`RSR`)**: An 8-bit shift register that stores the data bits as they are received. It is shifted left with each received bit, effectively assembling the serial data into a parallel byte.

#### Combinational Logic:

- **Control Signals**: Various control signals are derived from the state of the FSM and the configuration settings. These include signals to control the bit counter (`TC_BCnt`, `CE_RxSM`), to determine when to capture data into the output register (`CE_RD`), and to generate error flags (`ParErr`).

- **Parity Calculation**: The module calculates both odd and even parity for the received data to support parity error checking. The parity is computed using an XOR operation over the received data bits and the expected parity bit.

- **Error Handling**: The module can detect and signal parity errors (`ParErr`) and frame errors (incorrect stop bits). Errors trigger a transition to the error state (`pRcvError`), from which the FSM can recover and prepare for the next frame reception.

### 6. Internally Defined Signal Descriptions

- **`RxSM`**: The current state of the receiver FSM. It dictates the module's behavior at each step of the UART frame reception process.

- **`BCnt`**: A bit counter used to keep track of the number of bits received or processed in the current state. It is crucial for timing the reception of bits and transitioning between states at the correct moments.

- **`RSR`**: The Receive Shift Register, which accumulates the data bits of the UART frame as they are received.

- **`Err`**: A signal used to indicate a parity error based on the configuration and the received parity bit.

- **`RxSM_Wait`**, **`RxIdle`**, **`RxStart`**, **`RxShift`**, **`RxParity`**, **`RxStop`**, **`RxError`**: These signals are derived from the `RxSM` state and indicate the current phase of UART frame reception or error status. They are used for control logic and status indication.

- **`Rst_BCnt`**, **`TC_BCnt`**, **`CE_RxSM`**, **`CE_RD`**: Control signals for resetting the bit counter, indicating the counter terminal count, enabling state machine clocking, and capturing the received data into the output register, respectively.

- **`OddPar`**, **`EvnPar`**: Intermediate signals used in the calculation of odd and even parity for error checking.

- **`ParErr`**: A signal indicating a parity error has been detected based on the received data and the expected parity configuration.

The module's design allows for flexible UART frame reception with configurable parameters and robust error handling. Its state-driven approach ensures clear separation of concerns and stages within the UART communication protocol, facilitating debugging and further customization.