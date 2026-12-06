`timescale 1ns / 1ps

module tb_REQ_ADDRESS_RECOGNITION;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg        scl;
    wire       sda;
    reg        sda_drive;
    reg        sda_drive_val;
    wire       sda_in;
    wire       sda_out_en;

    // Pull-up modeling
    assign sda = sda_drive ? sda_drive_val : 1'bz;
    assign sda_in = sda;

    // Instantiate DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Internal state tracking
    reg [7:0] expected_sr;
    reg       expected_rw;
    reg [2:0] expected_state;
    reg       ack_received;

    // Clock generation
    localparam CLK_PERIOD = 1000; // 1us period, 500ns half period
    localparam T_HALF = CLK_PERIOD / 2;

    // Task: Generate I2C start condition
    task automatic i2c_start();
        begin
            // Ensure bus is idle (both high)
            sda_drive = 1'b1;
            sda_drive_val = 1'b1;
            scl = 1'b1;
            #(T_HALF);
            // SDA goes low while SCL is high
            sda_drive_val = 1'b0;
            #(T_HALF);
            scl = 1'b0;
            #(T_HALF);
        end
    endtask

    // Task: Generate I2C stop condition
    task automatic i2c_stop();
        begin
            // SCL low, SDA low
            scl = 1'b0;
            sda_drive_val = 1'b0;
            #(T_HALF);
            // SCL high
            scl = 1'b1;
            #(T_HALF);
            // SDA goes high while SCL is high
            sda_drive_val = 1'b1;
            #(T_HALF);
            // Release bus
            sda_drive = 1'b0;
            scl = 1'b1;
            #(T_HALF);
        end
    endtask

    // Task: Send one byte and optionally check ACK
    task automatic i2c_send_byte(input [7:0] data, input check_ack);
        integer i;
        begin
            for (i = 7; i >= 0; i = i - 1) begin
                // Drive data bit
                sda_drive_val = data[i];
                #(T_HALF / 2);
                // SCL high
                scl = 1'b1;
                #(T_HALF);
                // SCL low
                scl = 1'b0;
                #(T_HALF / 2);
            end

            // Release SDA for ACK
            sda_drive = 1'b0;
            #(T_HALF / 2);
            // SCL high for ACK bit
            scl = 1'b1;
            #(T_HALF / 4);
            if (check_ack) begin
                // Sample SDA during ACK clock high
                if (sda_in !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Expected ACK (SDA low) but got %b", sda_in);
                end
                ack_received = 1'b1;
            end
            #(T_HALF * 3/4);
            scl = 1'b0;
            #(T_HALF / 2);
            // Re-enable drive for next byte
            sda_drive = 1'b1;
        end
    endtask

    // Task: Send address byte (7-bit addr + R/W bit)
    task automatic i2c_send_address(input [6:0] addr, input rw_bit, input expect_ack);
        reg [7:0] addr_byte;
        begin
            addr_byte = {addr, rw_bit};
            i2c_send_byte(addr_byte, expect_ack);
        end
    endtask

    // Task: Initialize testbench
    task automatic init();
        begin
            scl = 1'b1;
            sda_drive = 1'b0; // Release bus initially
            sda_drive_val = 1'b1;
            ack_received = 1'b0;
            expected_sr = 8'h00;
            expected_rw = 1'b0;
            expected_state = 3'b000; // idle
            #(T_HALF * 2);
        end
    endtask

    // Task: Wait for DUT to process and check state
    task automatic check_dut_state(input [2:0] exp_state, input string msg);
        begin
            #(T_HALF); // Allow DUT to settle
            if (dut.state !== exp_state) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] %s - Expected state %b but got %b",
                       msg, exp_state, dut.state);
            end
        end
    endtask

    // Task: Check that my_adr is asserted
    task automatic check_my_adr(input logic expected, input string msg);
        begin
            #(T_HALF / 4);
            if (dut.my_adr !== expected) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] %s - Expected my_adr=%b but got %b",
                       msg, expected, dut.my_adr);
            end
        end
    endtask

    // Task: Check R/W bit captured
    task automatic check_rw_bit(input logic expected, input string msg);
        begin
            #(T_HALF / 4);
            if (dut.rw !== expected) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] %s - Expected rw=%b but got %b",
                       msg, expected, dut.rw);
            end
        end
    endtask

    // Task: Check shift register content
    task automatic check_sr(input [7:0] expected, input string msg);
        begin
            #(T_HALF / 4);
            if (dut.sr !== expected) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] %s - Expected sr=0x%h but got 0x%h",
                       msg, expected, dut.sr);
            end
        end
    endtask

    // ============================================
    // Test: address_match_write
    // ============================================
    task automatic test_address_match_write();
        begin
            $display("Running test: address_match_write");
            init();

            // Generate start condition
            i2c_start();

            // Send address with R/W=0 (write)
            i2c_send_address(I2C_ADR, 1'b0, 1'b1); // Expect ACK

            // Check my_adr was asserted
            check_my_adr(1'b1, "address_match_write");

            // Check R/W bit captured as 0
            check_rw_bit(1'b0, "address_match_write");

            // Check shift register contains the full address byte
            check_sr({I2C_ADR, 1'b0}, "address_match_write");

            // Check state transition to slave_ack
            check_dut_state(3'b001, "address_match_write"); // slave_ack

            // Verify ACK was received
            if (!ack_received) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] address_match_write - No ACK received from DUT");
            end

            // Generate stop condition
            i2c_stop();

            $display("PASS: address_match_write");
        end
    endtask

    // ============================================
    // Test: address_match_read
    // ============================================
    task automatic test_address_match_read();
        begin
            $display("Running test: address_match_read");
            init();

            // Generate start condition
            i2c_start();

            // Send address with R/W=1 (read)
            i2c_send_address(I2C_ADR, 1'b1, 1'b1); // Expect ACK

            // Check my_adr was asserted
            check_my_adr(1'b1, "address_match_read");

            // Check R/W bit captured as 1
            check_rw_bit(1'b1, "address_match_read");

            // Check shift register contains the full address byte
            check_sr({I2C_ADR, 1'b1}, "address_match_read");

            // Check state transition to slave_ack
            check_dut_state(3'b001, "address_match_read"); // slave_ack

            // Verify ACK was received
            if (!ack_received) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] address_match_read - No ACK received from DUT");
            end

            // Generate stop condition
            i2c_stop();

            $display("PASS: address_match_read");
        end
    endtask

    // ============================================
    // Test: address_mismatch
    // ============================================
    task automatic test_address_mismatch();
        reg [6:0] wrong_addr;
        begin
            $display("Running test: address_mismatch");

            // Test with a different address
            wrong_addr = I2C_ADR ^ 7'b010_1010; // Ensure different address
            if (wrong_addr == I2C_ADR) begin
                wrong_addr = I2C_ADR + 1; // Fallback
            end

            init();

            // Generate start condition
            i2c_start();

            // Send wrong address with R/W=0 (write)
            i2c_send_address(wrong_addr, 1'b0, 1'b0); // Expect NO ACK

            // Check my_adr is NOT asserted
            check_my_adr(1'b0, "address_mismatch");

            // Check state remains in idle (or at least not slave_ack)
            #(T_HALF);
            if (dut.state == 3'b001) begin // slave_ack
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] address_mismatch - State should not be slave_ack for mismatched address");
            end

            // Verify no ACK was received (SDA should remain high)
            if (ack_received) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] address_mismatch - ACK received for mismatched address");
            end

            // Generate stop condition
            i2c_stop();

            $display("PASS: address_mismatch");
        end
    endtask

    // ============================================
    // Test: address_mismatch_multiple
    // ============================================
    task automatic test_address_mismatch_multiple();
        reg [6:0] test_addr;
        integer i;
        begin
            $display("Running test: address_mismatch_multiple");

            // Test several mismatched addresses
            for (i = 0; i < 8; i = i + 1) begin
                test_addr = I2C_ADR ^ (1 << i); // Flip one bit at a time
                if (test_addr == I2C_ADR) continue; // Skip if same

                init();
                i2c_start();
                i2c_send_address(test_addr, 1'b0, 1'b0); // Expect NO ACK

                check_my_adr(1'b0, $sformatf("address_mismatch_multiple addr=0x%h", test_addr));

                if (dut.state == 3'b001) begin
                    $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] address_mismatch_multiple - State should not be slave_ack for addr=0x%h", test_addr);
                end

                if (ack_received) begin
                    $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] address_mismatch_multiple - ACK received for addr=0x%h", test_addr);
                end

                i2c_stop();
            end

            $display("PASS: address_mismatch_multiple");
        end
    endtask

    // ============================================
    // Test: address_match_after_mismatch
    // ============================================
    task automatic test_address_match_after_mismatch();
        reg [6:0] wrong_addr;
        begin
            $display("Running test: address_match_after_mismatch");

            wrong_addr = I2C_ADR ^ 7'b010_1010;
            if (wrong_addr == I2C_ADR) wrong_addr = I2C_ADR + 1;

            // First transaction: mismatched address
            init();
            i2c_start();
            i2c_send_address(wrong_addr, 1'b0, 1'b0);
            i2c_stop();

            // Second transaction: correct address
            #(T_HALF * 2);
            i2c_start();
            i2c_send_address(I2C_ADR, 1'b0, 1'b1); // Expect ACK

            check_my_adr(1'b1, "address_match_after_mismatch");
            check_rw_bit(1'b0, "address_match_after_mismatch");
            check_dut_state(3'b001, "address_match_after_mismatch");

            if (!ack_received) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] address_match_after_mismatch - No ACK received");
            end

            i2c_stop();

            $display("PASS: address_match_after_mismatch");
        end
    endtask

    // ============================================
    // Test: repeated_start_address_match
    // ============================================
    task automatic test_repeated_start_address_match();
        begin
            $display("Running test: repeated_start_address_match");

            init();

            // First start and address
            i2c_start();
            i2c_send_address(I2C_ADR, 1'b0, 1'b1); // Write, expect ACK
            check_my_adr(1'b1, "repeated_start first");
            check_dut_state(3'b001, "repeated_start first");

            // Repeated start (without stop)
            i2c_start();
            ack_received = 1'b0; // Reset ACK flag
            i2c_send_address(I2C_ADR, 1'b1, 1'b1); // Read, expect ACK
            check_my_adr(1'b1, "repeated_start second");
            check_rw_bit(1'b1, "repeated_start second");
            check_dut_state(3'b001, "repeated_start second");

            if (!ack_received) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] repeated_start_address_match - No ACK received on repeated start");
            end

            i2c_stop();

            $display("PASS: repeated_start_address_match");
        end
    endtask

    // ============================================
    // Test: address_edge_cases
    // ============================================
    task automatic test_address_edge_cases();
        reg [6:0] test_addr;
        begin
            $display("Running test: address_edge_cases");

            // Test all-zero address (should mismatch unless I2C_ADR is 0)
            test_addr = 7'b000_0000;
            init();
            i2c_start();
            i2c_send_address(test_addr, 1'b0, (test_addr == I2C_ADR) ? 1'b1 : 1'b0);
            if (test_addr == I2C_ADR) begin
                check_my_adr(1'b1, "edge_case all-zero match");
            end else begin
                check_my_adr(1'b0, "edge_case all-zero mismatch");
            end
            i2c_stop();

            // Test all-ones address
            test_addr = 7'b111_1111;
            #(T_HALF * 2);
            i2c_start();
            i2c_send_address(test_addr, 1'b0, (test_addr == I2C_ADR) ? 1'b1 : 1'b0);
            if (test_addr == I2C_ADR) begin
                check_my_adr(1'b1, "edge_case all-ones match");
            end else begin
                check_my_adr(1'b0, "edge_case all-ones mismatch");
            end
            i2c_stop();

            $display("PASS: address_edge_cases");
        end
    endtask

    // ============================================
    // Main test sequence
    // ============================================
    initial begin
        $display("============================================");
        $display("Starting REQ_ADDRESS_RECOGNITION tests");
        $display("DUT I2C_ADR = 0x%h", I2C_ADR);
        $display("============================================");

        // Run all tests
        test_address_match_write();
        test_address_match_read();
        test_address_mismatch();
        test_address_mismatch_multiple();
        test_address_match_after_mismatch();
        test_repeated_start_address_match();
        test_address_edge_cases();

        $display("============================================");
        $display("PASS: [REQ_ADDRESS_RECOGNITION]");
        $display("ALL TESTS PASSED");
        $display("============================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000000; // 10ms timeout
        $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Simulation timeout - tests did not complete");
    end

endmodule
