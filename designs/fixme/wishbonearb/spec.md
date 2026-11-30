### 1. Module Name

The name of this RTL module is `wishboneArb`, which stands for Wishbone Arbiter.

### 2. Module Functions

The `wishboneArb` module serves as an arbiter for a Wishbone bus, a popular bus architecture used in microcontroller and SoC (System on Chip) design for connecting different components such as CPUs, memory units, and peripherals. The primary function of this module is to manage access requests from multiple masters (in this case, three) to a shared resource on the bus, ensuring that only one master has control over the bus at any given time. This is crucial for preventing data corruption and ensuring the orderly flow of data within the system. The arbiter decides which master gets access based on a fixed priority scheme, where master 0 has the highest priority and master 2 has the lowest.

### 3. Input and Output Port Descriptions

#### Inputs:

- `clk`: Clock signal (input, 1 bit) - The clock signal for synchronizing the operation of the arbiter.
- `rst`: Reset signal (input, 1 bit) - Active high signal to reset the arbiter to its initial state.
- `addr0_i`, `addr1_i`, `addr2_i`: Address inputs (input, 8 bits each) - Address lines from the three masters requesting access to the bus.
- `data0_i`, `data1_i`, `data2_i`: Data inputs (input, 8 bits each) - Data lines from the three masters to be written to the bus when granted access.
- `stb0_i`, `stb1_i`, `stb2_i`: Strobe inputs (input, 1 bit each) - Signals indicating that the master is ready to start a transaction.
- `we0_i`, `we1_i`, `we2_i`: Write enable inputs (input, 1 bit each) - Signals indicating if the transaction is a write operation.
- `req0`, `req1`, `req2`: Request signals (input, 1 bit each) - Signals from the masters requesting access to the bus.

#### Outputs:

- `gnt0`, `gnt1`, `gnt2`: Grant signals (output, 1 bit each) - Signals indicating which master has been granted access to the bus.
- `addr_o`: Address output (output, 8 bits) - The address line to the bus, carrying the address from the granted master.
- `data_o`: Data output (output, 8 bits) - The data line to the bus, carrying the data from the granted master if it's a write operation.
- `stb_o`: Strobe output (output, 1 bit) - Signal indicating that the granted master is ready to start a transaction on the bus.
- `we_o`: Write enable output (output, 1 bit) - Signal indicating if the current transaction is a write operation.

### 4. Internal Working Principle

The `wishboneArb` module operates on a simple state machine principle with a fixed priority scheme to manage bus access requests from three masters. The state machine transitions through request states (`REQ_0`, `REQ_1`, `REQ_2`) corresponding to each master and grant states (`GNT_0`, `GNT_1`, `GNT_2`) when a master is granted access. The priority is hard-coded, with master 0 having the highest priority and master 2 the lowest.

Upon reset, all grant signals are deasserted, and the arbiter enters the `REQ_0` state, checking for access requests starting from the highest priority master. If a request is detected (`reqX == 1'b1`), the arbiter transitions to the corresponding grant state (`GNT_X`), asserting the grant signal (`gntX`) for that master and selecting its inputs (address, data, strobe, write enable) to be output to the bus. The arbiter remains in the grant state as long as the request signal is asserted, ensuring that the master retains control of the bus for the duration of its transaction. Once the transaction is complete (indicated by the deassertion of the request signal), the arbiter deasserts the grant signal and transitions to the next request state, continuing the process in a cyclic manner to check for requests from other masters.

### 5. Implementation Logic Explanation

The RTL module presented is a Wishbone bus arbiter designed to manage access to a shared resource by three different masters. The Wishbone bus is a popular communication bus used in microcontroller systems for connecting different components. The arbiter's primary function is to ensure that only one master can access the shared resource at any given time, thereby preventing data corruption and ensuring system stability.

#### Combinational Logic:

The module uses combinational logic to decide which master's signals are forwarded to the shared resource. This decision is based on the current value of the `muxSel` signal, which is determined by the arbiter's state machine. The combinational logic block, implemented in an `always @(*)` block, maps the inputs from the selected master (address, data, strobe, and write enable signals) to the outputs of the module, effectively connecting the chosen master to the shared resource.

#### Sequential Logic:

The core of the arbiter's functionality is implemented using sequential logic in an `always @(posedge clk)` block, which describes a state machine. This state machine cycles through states based on the requests from the masters (`req0`, `req1`, `req2`) and grants access (`gnt0`, `gnt1`, `gnt2`) to one master at a time. The state machine transitions between request states (`REQ_0`, `REQ_1`, `REQ_2`) and grant states (`GNT_0`, `GNT_1`, `GNT_2`) based on the presence of requests and the completion of granted transactions. The arbiter moves to the next request state if the current request is not active, ensuring a round-robin arbitration scheme. When a request is active, the corresponding grant state is entered, and the `muxSel` signal is updated to connect the requesting master to the shared resource. The grant is held as long as the request signal remains active, ensuring uninterrupted access for the master.

### 6. Internally Defined Signal Descriptions

- **`muxSel`**: A 2-bit signal that selects which master's signals are connected to the shared resource. Its value determines the path taken by the combinational logic to map master inputs to the shared resource outputs. The value of `muxSel` is updated by the state machine based on which master is currently granted access.

- **`arbSt`**: A 3-bit signal representing the current state of the arbiter's state machine. It cycles through request states (`REQ_0`, `REQ_1`, `REQ_2`) to check for active requests from the masters and grant states (`GNT_0`, `GNT_1`, `GNT_2`) when a master's request is being serviced. This signal dictates the arbiter's behavior at each clock cycle, ensuring that access to the shared resource is managed efficiently and fairly.

- **`gnt0`, `gnt1`, `gnt2`**: These 1-bit signals are outputs that indicate which master is currently granted access to the shared resource. Only one of these signals is asserted (`1`) at any given time, corresponding to the master that has been selected by the arbiter's state machine. These signals are used by the masters to know when they can safely access the shared resource.

The design employs a simple yet effective round-robin arbitration scheme, ensuring fair access to the shared resource for all masters. The use of a state machine for arbitration, combined with combinational logic for signal mapping, allows for a clear separation of concerns within the design, making it easier to understand, verify, and modify if necessary.