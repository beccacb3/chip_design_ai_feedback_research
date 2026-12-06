`timescale 1ns / 1ps

module tb_REQ_RESET_ON_START_STOP;
    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal DUT state access (for verification)
    // We need to probe internal signals. Since we cannot modify DUT,
    // we use hierarchical paths. Icarus Verilog supports this.
    // We'll check the state, sda_o, and ld signals.

    // Instantiate DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Pull-up for sda (weak pull-up to model open-drain)
    pullup(sda);

    // Task to drive SDA as master
    task drive_sda(input logic value);
        if (value) begin
            // Release SDA (let pull-up pull high)
            $display("TB: Releasing SDA at %0t", $time);
        end else begin
            // Drive SDA low
            force sda = 1'b0;
            $display("TB: Driving SDA low at %0t", $time);
        end
    endtask

    task release_sda();
        release sda;
        $display("TB: Releasing SDA (release) at %0t", $time);
    endtask

    // Task to generate a start condition
    task gen_start();
        $display("TB: Generating START condition at %0t", $time);
        // Ensure SCL is high, SDA is high initially
        scl = 1'b1;
        release_sda();
        #100;
        // SDA goes low while SCL is high
        drive_sda(1'b0);
        #100;
        // Then SCL goes low
        scl = 1'b0;
        #100;
    endtask

    // Task to generate a stop condition
    task gen_stop();
        $display("TB: Generating STOP condition at %0t", $time);
        // Ensure SCL is low, SDA is low
        scl = 1'b0;
        drive_sda(1'b0);
        #100;
        // SCL goes high
        scl = 1'b1;
        #100;
        // SDA goes high while SCL is high
        release_sda();
        #100;
    endtask

    // Task to send a byte and optionally check ack
    task send_byte(input [7:0] data, input check_ack);
        integer i;
        $display("TB: Sending byte 0x%h at %0t", data, $time);
        for (i = 7; i >= 0; i--) begin
            // Drive SDA with bit value
            if (data[i])
                release_sda();
            else
                drive_sda(1'b0);
            #50;
            // SCL high
            scl = 1'b1;
            #100;
            // SCL low
            scl = 1'b0;
            #50;
        end
        // Release SDA for ack
        release_sda();
        #50;
        // 9th clock for ack
        scl = 1'b1;
        if (check_ack) begin
            #50;
            // Check if SDA is pulled low by slave (ack)
            if (sda !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] Expected ACK (SDA low) but got %b", sda);
            end
        end
        #50;
        scl = 1'b0;
        #50;
    endtask

    // Task to read a byte from slave (master reads)
    task read_byte(output [7:0] data, input send_ack);
        integer i;
        $display("TB: Reading byte at %0t", $time);
        release_sda(); // Master releases SDA
        for (i = 7; i >= 0; i--) begin
            #50;
            scl = 1'b1;
            #50;
            data[i] = sda;
            #50;
            scl = 1'b0;
            #50;
        end
        // Send ack or nack
        #50;
        if (send_ack)
            drive_sda(1'b0);
        else
            release_sda();
        #50;
        scl = 1'b1;
        #100;
        scl = 1'b0;
        #50;
        release_sda();
    endtask

    // Task to check internal state
    task check_state(input [2:0] expected_state, input string msg);
        if (dut.state !== expected_state) begin
            $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: Expected state %b but got %b", msg, expected_state, dut.state);
        end
    endtask

    // Task to check sda_o is 1 (released)
    task check_sda_o_high(input string msg);
        if (dut.sda_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: Expected sda_o to be 1 (released) but got %b", msg, dut.sda_o);
        end
    endtask

    // Task to check ld is asserted (1)
    task check_ld_asserted(input string msg);
        if (dut.ld !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: Expected ld to be 1 (asserted) but got %b", msg, dut.ld);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        scl = 1'b1;
        release_sda();
        #200;

        // ============================================
        // Test 1: Start condition resets FSM to idle
        // ============================================
        $display("=== Test 1: Start condition reset ===");
        // First, get the DUT into a non-idle state.
        // We'll do a partial transaction: send start, address, but then send start again.
        gen_start();
        // Send address with write bit (0)
        send_byte({I2C_ADR, 1'b0}, 1); // Expect ack
        // Now DUT should be in get_mem_adr state (or similar)
        // Check that it's not idle
        if (dut.state == 3'b000) begin
            $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should not be idle after address ack");
        end
        // Now generate a new start condition (repeated start)
        // This should reset the FSM to idle, release sda_o, and assert ld.
        // We need to generate start: SDA low while SCL high, but currently SCL is low from previous.
        // We'll bring SCL high, then SDA high, then SDA low.
        scl = 1'b1;
        release_sda();
        #100;
        // Now SDA low while SCL high -> start
        drive_sda(1'b0);
        #100;
        scl = 1'b0;
        #100;
        // Now check internal signals
        check_state(3'b000, "After start condition");
        check_sda_o_high("After start condition");
        check_ld_asserted("After start condition");
        $display("Test 1 PASSED");

        // ============================================
        // Test 2: Stop condition resets FSM to idle
        // ============================================
        $display("=== Test 2: Stop condition reset ===");
        // Get DUT into non-idle state again
        gen_start();
        send_byte({I2C_ADR, 1'b0}, 1); // Expect ack
        // Now DUT is in get_mem_adr or similar
        if (dut.state == 3'b000) begin
            $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should not be idle after address ack (test2)");
        end
        // Generate stop condition
        gen_stop();
        // Check internal signals
        check_state(3'b000, "After stop condition");
        check_sda_o_high("After stop condition");
        check_ld_asserted("After stop condition");
        $display("Test 2 PASSED");

        // ============================================
        // Test 3: Start condition during data transfer
        // ============================================
        $display("=== Test 3: Start during data transfer ===");
        // Start a write transaction, send memory address, then start condition
        gen_start();
        send_byte({I2C_ADR, 1'b0}, 1); // Address + write, expect ack
        send_byte(8'h00, 1); // Memory address 0, expect ack
        // Now DUT should be in data state (waiting for data)
        if (dut.state !== 3'b100) begin
            $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should be in data state but got %b", dut.state);
        end
        // Generate start condition (repeated start)
        scl = 1'b1;
        release_sda();
        #100;
        drive_sda(1'b0);
        #100;
        scl = 1'b0;
        #100;
        // Check reset
        check_state(3'b000, "After start during data transfer");
        check_sda_o_high("After start during data transfer");
        check_ld_asserted("After start during data transfer");
        $display("Test 3 PASSED");

        // ============================================
        // Test 4: Stop condition during data transfer
        // ============================================
        $display("=== Test 4: Stop during data transfer ===");
        gen_start();
        send_byte({I2C_ADR, 1'b0}, 1);
        send_byte(8'h00, 1);
        // Now in data state
        if (dut.state !== 3'b100) begin
            $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should be in data state (test4) but got %b", dut.state);
        end
        // Generate stop
        gen_stop();
        check_state(3'b000, "After stop during data transfer");
        check_sda_o_high("After stop during data transfer");
        check_ld_asserted("After stop during data transfer");
        $display("Test 4 PASSED");

        // ============================================
        // Test 5: Start condition during read transfer
        // ============================================
        $display("=== Test 5: Start during read transfer ===");
        // Write some data first so we can read
        gen_start();
        send_byte({I2C_ADR, 1'b0}, 1); // Write
        send_byte(8'h00, 1); // Mem addr 0
        send_byte(8'hAA, 1); // Data
        gen_stop();

        // Now start a read transaction
        gen_start();
        send_byte({I2C_ADR, 1'b1}, 1); // Read
        // DUT should be in data state (sending data)
        // Wait a bit for state transition
        #200;
        if (dut.state !== 3'b100) begin
            $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should be in data state for read but got %b", dut.state);
        end
        // Generate start condition
        scl = 1'b1;
        release_sda();
        #100;
        drive_sda(1'b0);
        #100;
        scl = 1'b0;
        #100;
        check_state(3'b000, "After start during read transfer");
        check_sda_o_high("After start during read transfer");
        check_ld_asserted("After start during read transfer");
        $display("Test 5 PASSED");

        // ============================================
        // Test 6: Stop condition during read transfer
        // ============================================
        $display("=== Test 6: Stop during read transfer ===");
        gen_start();
        send_byte({I2C_ADR, 1'b1}, 1); // Read
        #200;
        if (dut.state !== 3'b100) begin
            $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should be in data state for read (test6) but got %b", dut.state);
        end
        gen_stop();
        check_state(3'b000, "After stop during read transfer");
        check_sda_o_high("After stop during read transfer");
        check_ld_asserted("After stop during read transfer");
        $display("Test 6 PASSED");

        // ============================================
        // Test 7: Start condition from idle (should stay idle)
        // ============================================
        $display("=== Test 7: Start from idle ===");
        // DUT should already be idle from previous stop
        check_state(3'b000, "Before start from idle");
        gen_start();
        // After start, it should still be idle? Actually, start detection triggers reset,
        // but then the FSM will transition to slave_ack on the next clock edges.
        // The requirement says: "On a start or stop condition, the FSM is reset to idle,
        // the SDA output is released (sda_o set to 1), and the bit counter load signal is asserted."
        // So immediately after start condition, these should be true.
        // We'll check right after start condition (before any SCL edges).
        // But gen_start() includes SCL going low at the end. The start condition is detected
        // when SDA goes low while SCL is high. We need to check at that moment.
        // Let's do a manual start to check at the exact moment.
        scl = 1'b1;
        release_sda();
        #100;
        drive_sda(1'b0); // Start condition
        #10; // Small delay for DUT to react
        check_state(3'b000, "Immediately after start condition");
        check_sda_o_high("Immediately after start condition");
        check_ld_asserted("Immediately after start condition");
        // Now complete the start by bringing SCL low
        scl = 1'b0;
        #100;
        $display("Test 7 PASSED");

        // ============================================
        // Test 8: Stop condition from idle
        // ============================================
        $display("=== Test 8: Stop from idle ===");
        // DUT is idle (after start, but we haven't sent address, so it might be in slave_ack?
        // Actually after start and SCL low, it's waiting for address. Let's bring it back to idle with a stop.
        gen_stop();
        // Now idle
        check_state(3'b000, "Before stop from idle");
        // Generate another stop
        gen_stop();
        // Check that it remains idle and sda_o is released, ld asserted
        check_state(3'b000, "After stop from idle");
        check_sda_o_high("After stop from idle");
        check_ld_asserted("After stop from idle");
        $display("Test 8 PASSED");

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_RESET_ON_START_STOP]");
        $finish;
    end

    // Monitor for unexpected states (optional)
    // Not required but helpful for debugging

endmodule
