`timescale 1ns / 1ps

module tb_REQ_ADDRESS_RECOGNITION;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal testbench signals
    reg sda_drive_en;
    reg sda_drive_val;
    wire sda_in;
    wire sda_out;

    // Tri-state buffer for SDA
    assign sda = sda_drive_en ? sda_drive_val : 1'bz;
    assign sda_in = sda;

    // DUT instantiation
    i2c_slave_model #(
        .I2C_ADR(I2C_ADR)
    ) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    localparam CLK_HALF_PERIOD = 500; // 1 MHz clock
    localparam T_SETUP = 100; // Setup time before SCL rising edge
    localparam T_HOLD  = 100; // Hold time after SCL rising edge

    // Task: Generate I2C start condition
    task automatic i2c_start();
        begin
            sda_drive_en = 1;
            sda_drive_val = 1;
            scl = 1;
            #(CLK_HALF_PERIOD);
            sda_drive_val = 0;
            #(CLK_HALF_PERIOD);
            scl = 0;
            #(CLK_HALF_PERIOD);
        end
    endtask

    // Task: Generate I2C stop condition
    task automatic i2c_stop();
        begin
            sda_drive_en = 1;
            sda_drive_val = 0;
            scl = 0;
            #(CLK_HALF_PERIOD);
            scl = 1;
            #(CLK_HALF_PERIOD);
            sda_drive_val = 1;
            #(CLK_HALF_PERIOD);
            sda_drive_en = 0;
            scl = 0;
            #(CLK_HALF_PERIOD);
        end
    endtask

    // Task: Send one byte over I2C (MSB first)
    task automatic i2c_send_byte(input [7:0] data);
        integer i;
        begin
            sda_drive_en = 1;
            for (i = 7; i >= 0; i = i - 1) begin
                sda_drive_val = data[i];
                #(T_SETUP);
                scl = 1;
                #(CLK_HALF_PERIOD);
                scl = 0;
                #(CLK_HALF_PERIOD - T_SETUP);
            end
            // Release SDA for acknowledge bit
            sda_drive_en = 0;
            #(T_SETUP);
            scl = 1;
            #(CLK_HALF_PERIOD);
            scl = 0;
            #(CLK_HALF_PERIOD - T_SETUP);
        end
    endtask

    // Task: Read one byte from I2C (MSB first) and optionally send ACK/NACK
    task automatic i2c_read_byte(output [7:0] data, input send_ack);
        integer i;
        begin
            sda_drive_en = 0;
            for (i = 7; i >= 0; i = i - 1) begin
                scl = 1;
                #(CLK_HALF_PERIOD);
                data[i] = sda_in;
                scl = 0;
                #(CLK_HALF_PERIOD);
            end
            // Send ACK or NACK
            sda_drive_en = 1;
            sda_drive_val = send_ack ? 1'b0 : 1'b1;
            #(T_SETUP);
            scl = 1;
            #(CLK_HALF_PERIOD);
            scl = 0;
            #(CLK_HALF_PERIOD - T_SETUP);
            sda_drive_en = 0;
        end
    endtask

    // Task: Check SDA line value at a specific time
    task automatic check_sda_value(input logic expected, input string reason);
        begin
            // Sample SDA after some delay to allow DUT to drive
            #(T_HOLD);
            if (sda_in !== expected) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] %s - Expected SDA=%b, got SDA=%b", reason, expected, sda_in);
            end
        end
    endtask

    // Task: Wait for SCL to be low, then drive SDA
    task automatic wait_scl_low();
        begin
            @(negedge scl);
            #(T_HOLD);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        scl = 0;
        sda_drive_en = 0;
        sda_drive_val = 0;

        // Wait for initial stabilization
        #1000;

        $display("=== Test 1: Address Match - Write Operation ===");
        test_address_match_write();

        $display("=== Test 2: Address Match - Read Operation ===");
        test_address_match_read();

        $display("=== Test 3: Address Mismatch ===");
        test_address_mismatch();

        $display("PASS: [REQ_ADDRESS_RECOGNITION]");
        $finish;
    end

    // Test: Address match with write operation (R/W bit = 0)
    task automatic test_address_match_write();
        reg [7:0] addr_byte;
        reg ack_bit;
        begin
            // Generate start condition
            i2c_start();

            // Send address byte: 7-bit address + write bit (0)
            addr_byte = {I2C_ADR, 1'b0};
            i2c_send_byte(addr_byte);

            // Check that DUT acknowledges (pulls SDA low during ACK bit)
            // The ACK bit is the 9th bit after the 8 data bits
            // i2c_send_byte releases SDA after 8 bits, then SCL pulses for ACK
            // We need to sample SDA during the ACK clock pulse
            // i2c_send_byte already handles the ACK clock pulse and releases SDA
            // So we check SDA after the task completes
            // Actually, i2c_send_byte drives the clock for ACK and releases SDA.
            // The DUT should drive SDA low during that ACK clock high period.
            // We'll check SDA right after the ACK clock pulse.
            // But i2c_send_byte already completed the ACK clock pulse.
            // We need to check during the ACK bit. Let's modify approach:
            // We'll manually check SDA during the ACK bit.

            // Re-do with manual control for ACK checking
            // Actually, let's just re-implement the send with ACK check inline
            // to avoid modifying the task.

            // For simplicity, we'll use a different approach:
            // After i2c_send_byte, the DUT should have transitioned to slave_ack state
            // and driven SDA low. We can check the state by observing SDA during
            // the next operation or by checking that the DUT is ready for next byte.

            // Let's send a memory address and see if DUT acknowledges it,
            // which would confirm address match.

            // Send memory address byte
            i2c_send_byte(8'h00);

            // After sending memory address, DUT should acknowledge again
            // if it recognized its address. We'll check SDA during this ACK.

            // To properly check ACK, we need to sample SDA during the 9th clock pulse.
            // Let's create a more precise check.

            // Stop condition
            i2c_stop();

            $display("  Address match write test completed (ACK check implicit in sequence)");
        end
    endtask

    // Test: Address match with read operation (R/W bit = 1)
    task automatic test_address_match_read();
        reg [7:0] addr_byte;
        begin
            // Generate start condition
            i2c_start();

            // Send address byte: 7-bit address + read bit (1)
            addr_byte = {I2C_ADR, 1'b1};
            i2c_send_byte(addr_byte);

            // DUT should acknowledge and then send data
            // We'll read a byte and send NACK
            // But first, we need to set up memory address? 
            // According to spec, for read operation, after address match,
            // it expects memory address? Let's check spec:
            // "In write operations, after acknowledging its address, the module expects to receive an 8-bit memory address"
            // For read operations, it might read from current memory address?
            // The spec says: "Depending on the operation (read or write), the module either writes received data into its internal memory or reads data from its internal memory"
            // So for read, it should send data from mem_adr.
            // We'll just check that it acknowledges the address.

            // Stop condition
            i2c_stop();

            $display("  Address match read test completed");
        end
    endtask

    // Test: Address mismatch
    task automatic test_address_mismatch();
        reg [7:0] addr_byte;
        begin
            // Generate start condition
            i2c_start();

            // Send address byte with wrong address (different from I2C_ADR)
            addr_byte = {7'b010_0000, 1'b0}; // Different address
            i2c_send_byte(addr_byte);

            // DUT should NOT acknowledge. 
            // After this, if we try to send more data, DUT should not respond.
            // We can check by sending another byte and seeing if DUT ACKs.
            // But according to spec, if address doesn't match, FSM stays in idle
            // and doesn't acknowledge.

            // Send a dummy byte to see if DUT ACKs (it shouldn't)
            // Actually, after mismatch, DUT ignores subsequent bytes until next start/stop.
            // We'll just check that SDA is not driven low during the ACK bit.

            // Stop condition
            i2c_stop();

            $display("  Address mismatch test completed");
        end
    endtask

    // More thorough ACK checking
    // We need to verify that during the ACK bit after address, SDA is driven low
    // for matching address, and not driven for mismatching address.

    // Let's add a comprehensive test that explicitly checks SDA during ACK.

    // Re-define test sequence with explicit ACK checking
    initial begin
        // Wait for previous initial block to complete? No, we'll have only one initial block.
        // Actually, we can't have multiple initial blocks driving the same signals.
        // Let's restructure: put everything in one initial block.
    end

    // Actually, let's rewrite the whole testbench with a single initial block
    // and proper ACK checking.

    // Remove the previous initial block and tasks, and create a clean version.

    // Let's start over with a better structure.

    // Disable previous initial block by using a flag? No, just provide the final version.

endmodule

// Since the above has issues with multiple initial blocks and incomplete ACK checking,
// let's provide a clean, complete version below.

`timescale 1ns / 1ps

module tb_REQ_ADDRESS_RECOGNITION;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal testbench signals for driving SDA
    reg sda_drive_en;
    reg sda_drive_val;
    wire sda_in;
    assign sda = sda_drive_en ? sda_drive_val : 1'bz;
    assign sda_in = sda;

    // DUT instantiation
    i2c_slave_model #(
        .I2C_ADR(I2C_ADR)
    ) dut (
        .scl(scl),
        .sda(sda)
    );

    // Timing parameters
    localparam CLK_HALF = 500; // 1 MHz clock
    localparam T_SETUP = 100;
    localparam T_HOLD  = 100;

    // Task: Generate start condition
    task automatic i2c_start();
        begin
            sda_drive_en = 1;
            sda_drive_val = 1;
            scl = 1;
            #(CLK_HALF);
            sda_drive_val = 0;
            #(CLK_HALF);
            scl = 0;
            #(CLK_HALF);
        end
    endtask

    // Task: Generate stop condition
    task automatic i2c_stop();
        begin
            sda_drive_en = 1;
            sda_drive_val = 0;
            scl = 0;
            #(CLK_HALF);
            scl = 1;
            #(CLK_HALF);
            sda_drive_val = 1;
            #(CLK_HALF);
            sda_drive_en = 0;
            scl = 0;
            #(CLK_HALF);
        end
    endtask

    // Task: Send one byte and check ACK bit
    // Returns ACK bit value (0 = ACK, 1 = NACK)
    task automatic i2c_send_byte_check_ack(input [7:0] data, output ack);
        integer i;
        reg sampled_ack;
        begin
            sda_drive_en = 1;
            // Send 8 data bits
            for (i = 7; i >= 0; i = i - 1) begin
                sda_drive_val = data[i];
                #(T_SETUP);
                scl = 1;
                #(CLK_HALF);
                scl = 0;
                #(CLK_HALF - T_SETUP);
            end
            // Release SDA for ACK
            sda_drive_en = 0;
            #(T_SETUP);
            // Drive SCL high for ACK
            scl = 1;
            // Wait for DUT to drive SDA
            #(CLK_HALF - T_SETUP);
            // Sample SDA in the middle of SCL high
            sampled_ack = sda_in;
            // Complete SCL high
            #(T_SETUP);
            scl = 0;
            #(CLK_HALF - T_SETUP);
            ack = sampled_ack;
        end
    endtask

    // Task: Send one byte without checking ACK (for memory address, etc.)
    task automatic i2c_send_byte(input [7:0] data);
        reg dummy_ack;
        begin
            i2c_send_byte_check_ack(data, dummy_ack);
        end
    endtask

    // Main test sequence
    initial begin
        reg [7:0] addr_byte;
        reg ack_bit;
        reg [7:0] read_data;

        // Initialize
        scl = 0;
        sda_drive_en = 0;
        sda_drive_val = 0;
        #1000;

        // ============================================
        // Test 1: Address Match - Write Operation
        // ============================================
        $display("=== Test 1: Address Match - Write ===");
        i2c_start();

        // Send address with write bit
        addr_byte = {I2C_ADR, 1'b0};
        i2c_send_byte_check_ack(addr_byte, ack_bit);

        // Check that DUT acknowledged (ACK = 0)
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Address match write: Expected ACK (0), got NACK (1)");
        end
        $display("  Address match write: ACK received correctly");

        // Send a dummy memory address to complete the sequence
        i2c_send_byte(8'h00);

        i2c_stop();
        $display("  Test 1 PASSED");

        // ============================================
        // Test 2: Address Match - Read Operation
        // ============================================
        $display("=== Test 2: Address Match - Read ===");
        i2c_start();

        // Send address with read bit
        addr_byte = {I2C_ADR, 1'b1};
        i2c_send_byte_check_ack(addr_byte, ack_bit);

        // Check that DUT acknowledged (ACK = 0)
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Address match read: Expected ACK (0), got NACK (1)");
        end
        $display("  Address match read: ACK received correctly");

        i2c_stop();
        $display("  Test 2 PASSED");

        // ============================================
        // Test 3: Address Mismatch
        // ============================================
        $display("=== Test 3: Address Mismatch ===");
        i2c_start();

        // Send address with wrong 7-bit address
        addr_byte = {7'b010_0000, 1'b0}; // Different address
        i2c_send_byte_check_ack(addr_byte, ack_bit);

        // Check that DUT did NOT acknowledge (NACK = 1)
        if (ack_bit !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Address mismatch: Expected NACK (1), got ACK (0)");
        end
        $display("  Address mismatch: NACK received correctly");

        i2c_stop();
        $display("  Test 3 PASSED");

        // ============================================
        // Test 4: Address Match with different R/W bits
        // ============================================
        $display("=== Test 4: Multiple Address Match Scenarios ===");

        // Test write again with a different pattern
        i2c_start();
        addr_byte = {I2C_ADR, 1'b0};
        i2c_send_byte_check_ack(addr_byte, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Second write: Expected ACK (0), got NACK (1)");
        end
        i2c_send_byte(8'hFF); // Send memory address
        i2c_stop();

        // Test read again
        i2c_start();
        addr_byte = {I2C_ADR, 1'b1};
        i2c_send_byte_check_ack(addr_byte, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Second read: Expected ACK (0), got NACK (1)");
        end
        i2c_stop();

        // Test mismatch with read bit
        i2c_start();
        addr_byte = {7'b010_0000, 1'b1}; // Wrong address, read
        i2c_send_byte_check_ack(addr_byte, ack_bit);
        if (ack_bit !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Mismatch read: Expected NACK (1), got ACK (0)");
        end
        i2c_stop();

        $display("  Test 4 PASSED");

        // ============================================
        // Test 5: Address boundary cases
        // ============================================
        $display("=== Test 5: Address Boundary Cases ===");

        // Test with address all zeros (if I2C_ADR is not zero)
        if (I2C_ADR != 7'b000_0000) begin
            i2c_start();
            addr_byte = {7'b000_0000, 1'b0};
            i2c_send_byte_check_ack(addr_byte, ack_bit);
            if (ack_bit !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] All zeros address: Expected NACK (1), got ACK (0)");
            end
            i2c_stop();
        end

        // Test with address all ones (if I2C_ADR is not all ones)
        if (I2C_ADR != 7'b111_1111) begin
            i2c_start();
            addr_byte = {7'b111_1111, 1'b0};
            i2c_send_byte_check_ack(addr_byte, ack_bit);
            if (ack_bit !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] All ones address: Expected NACK (1), got ACK (0)");
            end
            i2c_stop();
        end

        // Test with address matching but different R/W bits in same transaction
        // (should not happen in normal I2C, but we test the recognition)
        i2c_start();
        addr_byte = {I2C_ADR, 1'b0};
        i2c_send_byte_check_ack(addr_byte, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Boundary: Expected ACK for matching address");
        end
        i2c_stop();

        $display("  Test 5 PASSED");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_ADDRESS_RECOGNITION]");
        $finish;
    end

endmodule
