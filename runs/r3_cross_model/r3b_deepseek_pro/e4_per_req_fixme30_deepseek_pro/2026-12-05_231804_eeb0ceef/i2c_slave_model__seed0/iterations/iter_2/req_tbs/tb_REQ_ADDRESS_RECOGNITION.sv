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
    localparam T_IDLE_GAP = 5000; // Gap between transactions to ensure state reset

    // Task: Generate start condition
    task automatic i2c_start;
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
    task automatic i2c_stop;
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

    // Task: Wait for bus idle and DUT state reset
    task automatic i2c_wait_idle;
        begin
            sda_drive_en = 0;
            scl = 0;
            #(T_IDLE_GAP);
        end
    endtask

    // Main test sequence
    initial begin
        reg [7:0] addr_byte;
        reg ack_bit;

        // Initialize
        scl = 0;
        sda_drive_en = 0;
        sda_drive_val = 0;
        #1000;

        // ============================================
        // Test 1: Address Match - Write Operation
        // ============================================
        $display("=== Test 1: Address Match - Write ===");
        i2c_wait_idle();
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
        i2c_wait_idle();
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
        i2c_wait_idle();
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
        i2c_wait_idle();
        i2c_start();
        addr_byte = {I2C_ADR, 1'b0};
        i2c_send_byte_check_ack(addr_byte, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Second write: Expected ACK (0), got NACK (1)");
        end
        i2c_send_byte(8'hFF); // Send memory address
        i2c_stop();

        // Test read again
        i2c_wait_idle();
        i2c_start();
        addr_byte = {I2C_ADR, 1'b1};
        i2c_send_byte_check_ack(addr_byte, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Second read: Expected ACK (0), got NACK (1)");
        end
        i2c_stop();

        // Test mismatch with read bit
        i2c_wait_idle();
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
            i2c_wait_idle();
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
            i2c_wait_idle();
            i2c_start();
            addr_byte = {7'b111_1111, 1'b0};
            i2c_send_byte_check_ack(addr_byte, ack_bit);
            if (ack_bit !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] All ones address: Expected NACK (1), got ACK (0)");
            end
            i2c_stop();
        end

        // Test with address matching but different R/W bits in same transaction
        i2c_wait_idle();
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
