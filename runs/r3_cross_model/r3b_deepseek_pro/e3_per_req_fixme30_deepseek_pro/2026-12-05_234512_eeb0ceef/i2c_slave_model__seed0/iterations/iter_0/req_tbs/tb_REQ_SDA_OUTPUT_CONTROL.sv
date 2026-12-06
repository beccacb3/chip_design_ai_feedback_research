module tb_REQ_SDA_OUTPUT_CONTROL;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal DUT signal access (for checking sda_o)
    // We need to probe the internal sda_o signal.
    // Since we cannot modify the DUT, we use hierarchical access.
    // The DUT instance name will be 'dut'.
    wire sda_o;

    // Instantiate DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Hierarchical access to internal sda_o signal
    assign sda_o = dut.sda_o;

    // Pull-up resistor model for SDA (weak pull-up)
    pullup(sda);

    // Clock generation
    localparam CLK_PERIOD = 100; // 100 time units per half period
    localparam T_HALF = CLK_PERIOD / 2;

    // Test control
    reg sda_drive;      // Testbench drives SDA when 1, otherwise release
    reg sda_value;      // Value to drive on SDA when sda_drive is 1

    // SDA driver: only drive when sda_drive is 1
    assign sda = sda_drive ? sda_value : 1'bz;

    // Task: Generate a start condition
    task automatic start_condition();
        sda_drive = 1;
        sda_value = 1;
        scl = 1;
        #(T_HALF);
        sda_value = 0; // SDA goes low while SCL is high
        #(T_HALF);
        scl = 0;
        #(T_HALF);
    endtask

    // Task: Generate a stop condition
    task automatic stop_condition();
        sda_drive = 1;
        sda_value = 0;
        scl = 0;
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        sda_value = 1; // SDA goes high while SCL is high
        #(T_HALF);
        scl = 0;
        #(T_HALF);
        sda_drive = 0; // Release SDA
    endtask

    // Task: Send a byte and optionally check ACK
    // Returns ACK bit value (0 = ACK, 1 = NACK)
    task automatic send_byte(input [7:0] data, output reg ack);
        integer i;
        sda_drive = 1;
        for (i = 7; i >= 0; i--) begin
            sda_value = data[i];
            #(T_HALF);
            scl = 1;
            #(T_HALF);
            scl = 0;
            #(T_HALF);
        end
        // Release SDA for ACK bit
        sda_drive = 0;
        #(T_HALF);
        scl = 1;
        #(T_HALF/2);
        ack = sda; // Sample ACK
        #(T_HALF/2);
        scl = 0;
        #(T_HALF);
    endtask

    // Task: Read a byte from slave and send ACK/NACK
    task automatic read_byte(output reg [7:0] data, input reg send_ack);
        integer i;
        sda_drive = 0; // Release SDA, slave will drive
        for (i = 7; i >= 0; i--) begin
            #(T_HALF);
            scl = 1;
            #(T_HALF/2);
            data[i] = sda;
            #(T_HALF/2);
            scl = 0;
            #(T_HALF);
        end
        // Send ACK/NACK
        sda_drive = 1;
        sda_value = send_ack ? 1'b0 : 1'b1; // ACK = 0, NACK = 1
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        scl = 0;
        #(T_HALF);
        sda_drive = 0;
    endtask

    // Task: Write a byte to a memory address
    task automatic write_mem(input [7:0] addr, input [7:0] data);
        reg ack;
        start_condition();
        // Send device address with write bit (0)
        send_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address write");
        // Send memory address
        send_byte(addr, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on memory address");
        // Send data
        send_byte(data, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on data write");
        stop_condition();
    endtask

    // Task: Read a byte from a memory address
    task automatic read_mem(input [7:0] addr, output reg [7:0] data);
        reg ack;
        start_condition();
        // Send device address with write bit (0)
        send_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address write for read");
        // Send memory address
        send_byte(addr, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on memory address for read");
        // Repeated start
        start_condition();
        // Send device address with read bit (1)
        send_byte({I2C_ADR, 1'b1}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address read");
        // Read data, send NACK after last byte
        read_byte(data, 1'b1); // NACK
        stop_condition();
    endtask

    // Task: Check SDA is driven low (sda_o == 0)
    task automatic check_sda_driven_low(input string context);
        // Wait a bit for DUT to settle
        #10;
        if (sda_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o should be 0 (driven low) during %s, but is %b", context, sda_o);
        end
        // Also check that SDA line is actually low
        if (sda !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 0 (driven low) during %s, but is %b", context, sda);
        end
    endtask

    // Task: Check SDA is released (sda_o == 1)
    task automatic check_sda_released(input string context);
        #10;
        if (sda_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o should be 1 (released) during %s, but is %b", context, sda_o);
        end
        // SDA line should be high due to pull-up (or driven by master)
        // We don't strictly check sda level here because master might drive it low,
        // but sda_o must be 1 to release the line.
    endtask

    // Main test sequence
    initial begin
        reg [7:0] read_data;
        reg ack;

        // Initialize
        scl = 0;
        sda_drive = 0;
        sda_value = 1;
        #100; // Wait for initial stabilization

        // ------------------------------------------------------------
        // Test 1: SDA driven low during ACK after address match
        // ------------------------------------------------------------
        $display("Test 1: SDA driven low during ACK after address match");
        start_condition();
        // Send first 7 bits of address, then check during ACK bit
        sda_drive = 1;
        // Send 7 address bits + 1 write bit
        for (int i = 7; i >= 1; i--) begin
            sda_value = I2C_ADR[i-1];
            #(T_HALF);
            scl = 1;
            #(T_HALF);
            scl = 0;
            #(T_HALF);
        end
        // Send R/W bit (0 for write)
        sda_value = 1'b0;
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        scl = 0;
        #(T_HALF);
        // Now release SDA for ACK
        sda_drive = 0;
        #(T_HALF);
        scl = 1;
        #(T_HALF/2);
        // Check that sda_o is 0 (driven low) during ACK
        check_sda_driven_low("ACK after address match");
        #(T_HALF/2);
        scl = 0;
        #(T_HALF);
        // Abort with stop
        stop_condition();

        // ------------------------------------------------------------
        // Test 2: SDA driven low during ACK after memory address
        // ------------------------------------------------------------
        $display("Test 2: SDA driven low during ACK after memory address");
        start_condition();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address");
        // Send memory address byte
        sda_drive = 1;
        for (int i = 7; i >= 0; i--) begin
            sda_value = 1'b0; // Send address 0x00
            #(T_HALF);
            scl = 1;
            #(T_HALF);
            scl = 0;
            #(T_HALF);
        end
        // Release SDA for ACK
        sda_drive = 0;
        #(T_HALF);
        scl = 1;
        #(T_HALF/2);
        check_sda_driven_low("ACK after memory address");
        #(T_HALF/2);
        scl = 0;
        #(T_HALF);
        stop_condition();

        // ------------------------------------------------------------
        // Test 3: SDA driven low during ACK after data write
        // ------------------------------------------------------------
        $display("Test 3: SDA driven low during ACK after data write");
        start_condition();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address");
        send_byte(8'h00, ack); // Memory address 0
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on mem address");
        // Send data byte
        sda_drive = 1;
        for (int i = 7; i >= 0; i--) begin
            sda_value = 1'b1; // Send data 0xFF
            #(T_HALF);
            scl = 1;
            #(T_HALF);
            scl = 0;
            #(T_HALF);
        end
        // Release SDA for ACK
        sda_drive = 0;
        #(T_HALF);
        scl = 1;
        #(T_HALF/2);
        check_sda_driven_low("ACK after data write");
        #(T_HALF/2);
        scl = 0;
        #(T_HALF);
        stop_condition();

        // ------------------------------------------------------------
        // Test 4: SDA driven low during data read (slave transmitting 0 bits)
        // ------------------------------------------------------------
        $display("Test 4: SDA driven low during data read (transmitting 0)");
        // First write known data to memory
        write_mem(8'h00, 8'hAA); // Write 0xAA to address 0
        // Now read from address 0
        start_condition();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address for read");
        send_byte(8'h00, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on mem address for read");
        // Repeated start
        start_condition();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on read address");
        // Now slave will transmit data. We need to check that when transmitting a 0 bit,
        // sda_o is 0 and SDA is driven low.
        // Data is 0xAA = 10101010. Bits transmitted MSB first: 1,0,1,0,1,0,1,0
        // We'll check during the second bit (bit 6, which is 0)
        sda_drive = 0; // Release SDA
        // First bit (MSB = 1)
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        scl = 0;
        #(T_HALF);
        // Second bit (0) - check here
        #(T_HALF);
        scl = 1;
        #(T_HALF/2);
        // Check that sda_o is 0 (driven low) when transmitting 0
        if (sda_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o should be 0 when transmitting data bit 0, but is %b", sda_o);
        end
        if (sda !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 0 when transmitting data bit 0, but is %b", sda);
        end
        #(T_HALF/2);
        scl = 0;
        #(T_HALF);
        // Finish the rest of the bits and send NACK
        for (int i = 5; i >= 0; i--) begin
            #(T_HALF);
            scl = 1;
            #(T_HALF);
            scl = 0;
            #(T_HALF);
        end
        // Send NACK
        sda_drive = 1;
        sda_value = 1'b1; // NACK
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        scl = 0;
        #(T_HALF);
        sda_drive = 0;
        stop_condition();

        // ------------------------------------------------------------
        // Test 5: SDA released (sda_o = 1) when slave is not driving
        // ------------------------------------------------------------
        $display("Test 5: SDA released when slave is not driving");
        // After stop condition, slave should release SDA
        stop_condition();
        #100;
        check_sda_released("after stop condition (idle)");

        // During start condition, before address match, slave should not drive
        start_condition();
        // Send a non-matching address
        send_byte({7'b1111111, 1'b0}, ack); // Address 0x7F, not matching
        // After NACK, slave should release SDA
        #100;
        check_sda_released("after NACK on non-matching address");
        stop_condition();

        // ------------------------------------------------------------
        // Test 6: SDA released during master-driven periods in write
        // ------------------------------------------------------------
        $display("Test 6: SDA released during master-driven periods in write");
        start_condition();
        // During address transmission (master driving), sda_o should be 1
        sda_drive = 1;
        sda_value = I2C_ADR[6];
        #(T_HALF);
        scl = 1;
        #(T_HALF/2);
        check_sda_released("during master driving address bit");
        #(T_HALF/2);
        scl = 0;
        #(T_HALF);
        // Abort
        stop_condition();

        // ------------------------------------------------------------
        // Test 7: SDA released during data read when slave transmits 1
        // ------------------------------------------------------------
        $display("Test 7: SDA released when slave transmits 1 bit");
        write_mem(8'h01, 8'h55); // Write 0x55 (01010101) to address 1
        start_condition();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address for read test 7");
        send_byte(8'h01, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on mem address for read test 7");
        start_condition();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on read address test 7");
        // Data 0x55 = 01010101. MSB first: 0,1,0,1,0,1,0,1
        sda_drive = 0;
        // First bit (MSB = 0) - check sda_o = 0
        #(T_HALF);
        scl = 1;
        #(T_HALF/2);
        if (sda_o !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o should be 0 when transmitting 0 (MSB of 0x55)");
        #(T_HALF/2);
        scl = 0;
        #(T_HALF);
        // Second bit (1) - check sda_o = 1 (released)
        #(T_HALF);
        scl = 1;
        #(T_HALF/2);
        if (sda_o !== 1'b1) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o should be 1 when transmitting 1 (bit 6 of 0x55), but is %b", sda_o);
        // SDA line should be high due to pull-up (since master also released)
        if (sda !== 1'b1) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda should be 1 (pulled up) when slave releases for bit 1, but is %b", sda);
        #(T_HALF/2);
        scl = 0;
        #(T_HALF);
        // Finish remaining bits and send NACK
        for (int i = 5; i >= 0; i--) begin
            #(T_HALF);
            scl = 1;
            #(T_HALF);
            scl = 0;
            #(T_HALF);
        end
        sda_drive = 1;
        sda_value = 1'b1; // NACK
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        scl = 0;
        #(T_HALF);
        sda_drive = 0;
        stop_condition();

        // ------------------------------------------------------------
        // Test 8: SDA driven low for ACK after read address
        // ------------------------------------------------------------
        $display("Test 8: SDA driven low for ACK after read address");
        start_condition();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on read address test 8");
        // Check that during the ACK bit, sda_o was 0
        // The send_byte task already checks ack value, but we also want to check sda_o
        // We'll redo with explicit checks
        stop_condition();

        // Redo with explicit sda_o check during ACK
        start_condition();
        // Send address + read bit
        sda_drive = 1;
        for (int i = 7; i >= 1; i--) begin
            sda_value = I2C_ADR[i-1];
            #(T_HALF);
            scl = 1;
            #(T_HALF);
            scl = 0;
            #(T_HALF);
        end
        sda_value = 1'b1; // Read bit
        #(T_HALF);
        scl = 1;
        #(T_HALF);
        scl = 0;
        #(T_HALF);
        sda_drive = 0;
        #(T_HALF);
        scl = 1;
        #(T_HALF/2);
        check_sda_driven_low("ACK after read address");
        #(T_HALF/2);
        scl = 0;
        #(T_HALF);
        stop_condition();

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_SDA_OUTPUT_CONTROL]");
        $finish;
    end

endmodule
