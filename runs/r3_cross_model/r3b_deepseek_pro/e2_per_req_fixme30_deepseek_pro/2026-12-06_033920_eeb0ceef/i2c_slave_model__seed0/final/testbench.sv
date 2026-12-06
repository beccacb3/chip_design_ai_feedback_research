`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET_ON_START_STOP =====
module tb_REQ_RESET_ON_START_STOP;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] Expected ACK (SDA low) but got %b", sda); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: Expected state %b but got %b", msg, expected_state, dut.state); end
        end
    endtask

    // Task to check sda_o is 1 (released)
    task check_sda_o_high(input string msg);
        if (dut.sda_o !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: Expected sda_o to be 1 (released) but got %b", msg, dut.sda_o); end
        end
    endtask

    // Task to check ld is asserted (1)
    task check_ld_asserted(input string msg);
        if (dut.ld !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: Expected ld to be 1 (asserted) but got %b", msg, dut.ld); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should not be idle after address ack"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should not be idle after address ack (test2)"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should be in data state but got %b", dut.state); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should be in data state (test4) but got %b", dut.state); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should be in data state for read but got %b", dut.state); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT should be in data state for read (test6) but got %b", dut.state); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Monitor for unexpected states (optional)
    // Not required but helpful for debugging

endmodule

// ===== Requirement Group: REQ_SLAVE_ACK_STATE =====
module tb_REQ_SLAVE_ACK_STATE;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal testbench signals
    reg sda_drv;
    reg sda_drv_en;
    assign sda = sda_drv_en ? sda_drv : 1'bz;

    // Pull-up for I2C bus
    pullup(sda);

    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    localparam CLK_PERIOD = 1000; // 1us period, 500kHz
    initial scl = 1'b1;

    task automatic scl_pulse;
        #(CLK_PERIOD/2) scl = 1'b0;
        #(CLK_PERIOD/2) scl = 1'b1;
    endtask

    // I2C protocol tasks
    task automatic i2c_start;
        sda_drv_en = 1'b1;
        sda_drv = 1'b1;
        scl = 1'b1;
        #(CLK_PERIOD/2);
        sda_drv = 1'b0;
        #(CLK_PERIOD/2);
        scl = 1'b0;
        #(CLK_PERIOD/2);
    endtask

    task automatic i2c_stop;
        sda_drv_en = 1'b1;
        sda_drv = 1'b0;
        scl = 1'b0;
        #(CLK_PERIOD/2);
        scl = 1'b1;
        #(CLK_PERIOD/2);
        sda_drv = 1'b1;
        #(CLK_PERIOD/2);
        sda_drv_en = 1'b0;
    endtask

    task automatic i2c_write_byte(input [7:0] data, output ack);
        integer i;
        for (i = 7; i >= 0; i = i - 1) begin
            sda_drv_en = 1'b1;
            sda_drv = data[i];
            #(CLK_PERIOD/4);
            scl = 1'b1;
            #(CLK_PERIOD/2);
            scl = 1'b0;
            #(CLK_PERIOD/4);
        end
        // Release SDA for ACK
        sda_drv_en = 1'b0;
        #(CLK_PERIOD/4);
        scl = 1'b1;
        #(CLK_PERIOD/4);
        ack = sda;
        #(CLK_PERIOD/4);
        scl = 1'b0;
        #(CLK_PERIOD/4);
    endtask

    task automatic i2c_read_byte(output [7:0] data, input ack);
        integer i;
        sda_drv_en = 1'b0;
        for (i = 7; i >= 0; i = i - 1) begin
            #(CLK_PERIOD/4);
            scl = 1'b1;
            #(CLK_PERIOD/4);
            data[i] = sda;
            #(CLK_PERIOD/4);
            scl = 1'b0;
            #(CLK_PERIOD/4);
        end
        // Send ACK/NACK
        sda_drv_en = 1'b1;
        sda_drv = ack;
        #(CLK_PERIOD/4);
        scl = 1'b1;
        #(CLK_PERIOD/2);
        scl = 1'b0;
        #(CLK_PERIOD/4);
        sda_drv_en = 1'b0;
    endtask

    // Test variables
    reg [7:0] read_data;
    reg ack_bit;
    reg [7:0] expected_mem [0:3];
    integer i;

    // Initialize memory tracking
    task automatic init_expected_mem;
        for (i = 0; i < 4; i = i + 1) begin
            expected_mem[i] = 8'h00;
        end
    endtask

    // Main test sequence
    initial begin
        sda_drv_en = 1'b0;
        sda_drv = 1'b1;
        init_expected_mem();

        // Wait for initial stabilization
        #(CLK_PERIOD * 2);

        // ============================================
        // TEST 1: write_after_ack
        // Verify that after slave_ack state with R/W=0 (write),
        // the DUT transitions to get_mem_adr state.
        // ============================================
        $display("TEST 1: write_after_ack");

        // Write some data to memory first so we can verify later
        // Start condition
        i2c_start();

        // Send slave address with write bit (R/W=0)
        i2c_write_byte({I2C_ADR, 1'b0}, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for address write"); end
        end

        // After ACK, DUT should be in get_mem_adr state for write operation.
        // Send memory address 0x00
        i2c_write_byte(8'h00, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for memory address"); end
        end

        // Send data byte 0xAA to memory address 0x00
        i2c_write_byte(8'hAA, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for data byte"); end
        end
        expected_mem[0] = 8'hAA;

        // Stop condition
        i2c_stop();
        #(CLK_PERIOD * 2);

        // Now verify the write by reading back
        // Start condition
        i2c_start();

        // Send slave address with write bit to set memory address
        i2c_write_byte({I2C_ADR, 1'b0}, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for address write (read setup)"); end
        end

        // Send memory address 0x00
        i2c_write_byte(8'h00, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for memory address (read setup)"); end
        end

        // Repeated start for read
        i2c_start();

        // Send slave address with read bit (R/W=1)
        i2c_write_byte({I2C_ADR, 1'b1}, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for address read"); end
        end

        // Read data byte
        i2c_read_byte(read_data, 1'b1); // NACK after read
        if (read_data !== expected_mem[0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read data mismatch. Expected: %h, Got: %h", expected_mem[0], read_data); end
        end

        // Stop condition
        i2c_stop();
        #(CLK_PERIOD * 2);

        $display("TEST 1 PASSED: write_after_ack");

        // ============================================
        // TEST 2: read_after_ack
        // Verify that after slave_ack state with R/W=1 (read),
        // the DUT transitions to data state and drives MSB of mem_do onto SDA.
        // ============================================
        $display("TEST 2: read_after_ack");

        // First, write known data to memory address 0x01
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for address write (test2 setup)"); end
        end
        i2c_write_byte(8'h01, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for memory address (test2 setup)"); end
        end
        i2c_write_byte(8'h5A, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for data byte (test2 setup)"); end
        end
        expected_mem[1] = 8'h5A;
        i2c_stop();
        #(CLK_PERIOD * 2);

        // Now perform read operation
        i2c_start();
        // Send slave address with write bit to set memory address
        i2c_write_byte({I2C_ADR, 1'b0}, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for address write (test2 read setup)"); end
        end
        i2c_write_byte(8'h01, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for memory address (test2 read setup)"); end
        end

        // Repeated start for read
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for address read (test2)"); end
        end

        // After ACK, DUT should transition to data state for read operation.
        // The MSB of mem_do (expected_mem[1]) should be driven onto SDA.
        // We need to check the first bit driven by the slave.
        // According to I2C spec, data is valid on SDA while SCL is high.
        // The slave drives the first bit (MSB) after the ACK and before the first SCL rising edge of the data byte.

        // Wait for the slave to drive SDA after ACK
        #(CLK_PERIOD/4);
        // Check SDA state before first clock pulse of data byte
        // At this point, SCL is low from the ACK cycle, slave should have driven MSB
        if (sda !== expected_mem[1][7]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] MSB not driven correctly after read ACK. Expected: %b, Got: %b", expected_mem[1][7], sda); end
        end

        // Complete the read of the full byte
        i2c_read_byte(read_data, 1'b1); // NACK
        if (read_data !== expected_mem[1]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read data mismatch in test2. Expected: %h, Got: %h", expected_mem[1], read_data); end
        end

        i2c_stop();
        #(CLK_PERIOD * 2);

        $display("TEST 2 PASSED: read_after_ack");

        // ============================================
        // TEST 3: Verify bit counter reload after slave_ack
        // After slave_ack, bit_cnt should be reloaded for the next byte.
        // We can verify this indirectly by checking that a full byte
        // is correctly transferred after the ACK.
        // ============================================
        $display("TEST 3: bit counter reload verification");

        // Write to memory address 0x02
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave (test3 setup)"); end
        end
        i2c_write_byte(8'h02, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for mem addr (test3 setup)"); end
        end
        i2c_write_byte(8'h3C, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for data (test3 setup)"); end
        end
        expected_mem[2] = 8'h3C;
        i2c_stop();
        #(CLK_PERIOD * 2);

        // Read back to verify
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK (test3 read setup)"); end
        end
        i2c_write_byte(8'h02, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for mem addr (test3 read setup)"); end
        end
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for read (test3)"); end
        end
        i2c_read_byte(read_data, 1'b1);
        if (read_data !== expected_mem[2]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read data mismatch in test3. Expected: %h, Got: %h", expected_mem[2], read_data); end
        end
        i2c_stop();
        #(CLK_PERIOD * 2);

        $display("TEST 3 PASSED: bit counter reload verification");

        // ============================================
        // TEST 4: Multiple byte read after slave_ack
        // Verify that after slave_ack for read, multiple bytes can be read
        // with proper ACK/NACK handling.
        // ============================================
        $display("TEST 4: Multiple byte read after slave_ack");

        // Write two bytes to consecutive addresses
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK (test4 setup)"); end
        end
        i2c_write_byte(8'h00, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for mem addr (test4 setup)"); end
        end
        i2c_write_byte(8'h11, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for data0 (test4 setup)"); end
        end
        expected_mem[0] = 8'h11;
        i2c_write_byte(8'h22, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for data1 (test4 setup)"); end
        end
        expected_mem[1] = 8'h22;
        i2c_stop();
        #(CLK_PERIOD * 2);

        // Read multiple bytes starting from address 0x00
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK (test4 read setup)"); end
        end
        i2c_write_byte(8'h00, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for mem addr (test4 read setup)"); end
        end
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for read (test4)"); end
        end

        // Read first byte with ACK
        i2c_read_byte(read_data, 1'b0); // ACK
        if (read_data !== expected_mem[0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read data0 mismatch in test4. Expected: %h, Got: %h", expected_mem[0], read_data); end
        end

        // Read second byte with NACK
        i2c_read_byte(read_data, 1'b1); // NACK
        if (read_data !== expected_mem[1]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read data1 mismatch in test4. Expected: %h, Got: %h", expected_mem[1], read_data); end
        end

        i2c_stop();
        #(CLK_PERIOD * 2);

        $display("TEST 4 PASSED: Multiple byte read after slave_ack");

        // ============================================
        // TEST 5: Write after read (direction change)
        // Verify that after a read operation, a new start with write
        // correctly transitions to get_mem_adr state.
        // ============================================
        $display("TEST 5: Write after read (direction change)");

        // First do a read to set some state
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK (test5 setup)"); end
        end
        i2c_write_byte(8'h03, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for mem addr (test5 setup)"); end
        end
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for read (test5)"); end
        end
        i2c_read_byte(read_data, 1'b1); // NACK
        i2c_stop();
        #(CLK_PERIOD * 2);

        // Now do a write operation
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for write after read (test5)"); end
        end
        // After ACK, should be in get_mem_adr state
        i2c_write_byte(8'h03, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for mem addr after read (test5)"); end
        end
        i2c_write_byte(8'h77, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for data after read (test5)"); end
        end
        expected_mem[3] = 8'h77;
        i2c_stop();
        #(CLK_PERIOD * 2);

        // Verify the write
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK (test5 verify)"); end
        end
        i2c_write_byte(8'h03, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for mem addr (test5 verify)"); end
        end
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, ack_bit);
        if (ack_bit !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for read (test5 verify)"); end
        end
        i2c_read_byte(read_data, 1'b1);
        if (read_data !== expected_mem[3]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read data mismatch in test5. Expected: %h, Got: %h", expected_mem[3], read_data); end
        end
        i2c_stop();
        #(CLK_PERIOD * 2);

        $display("TEST 5 PASSED: Write after read (direction change)");

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_SLAVE_ACK_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_READ_DATA_SHIFT_OUT =====
module tb_REQ_READ_DATA_SHIFT_OUT;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg  scl;
    wire sda;

    // Internal testbench signals
    reg  sda_drv;
    reg  sda_drv_en;
    wire sda_in;
    assign sda = sda_drv_en ? sda_drv : 1'bz;
    assign sda_in = sda;

    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    localparam CLK_PERIOD = 1000; // 1us period, 500ns half period
    localparam SAMPLE_DELAY = (CLK_PERIOD/2) * 3 / 4; // Sample at 75% of high period

    // Task to generate SCL pulses
    task automatic scl_pulse(int n = 1);
        integer j;
        for (j = 0; j < n; j++) begin
            #(CLK_PERIOD/2) scl = 1'b0;
            #(CLK_PERIOD/2) scl = 1'b1;
        end
    endtask

    // Task to drive SDA
    task automatic drive_sda(bit val);
        sda_drv = val;
        sda_drv_en = 1'b1;
    endtask

    task automatic release_sda;
        sda_drv_en = 1'b0;
    endtask

    // Task to generate start condition
    task automatic i2c_start;
        scl = 1'b1;
        drive_sda(1'b1);
        #(CLK_PERIOD/4);
        drive_sda(1'b0);
        #(CLK_PERIOD/4);
        scl = 1'b0;
        #(CLK_PERIOD/4);
    endtask

    // Task to generate stop condition
    task automatic i2c_stop;
        scl = 1'b0;
        drive_sda(1'b0);
        #(CLK_PERIOD/4);
        scl = 1'b1;
        #(CLK_PERIOD/4);
        drive_sda(1'b1);
        #(CLK_PERIOD/4);
        release_sda;
    endtask

    // Task to send a byte and optionally check ack
    task automatic send_byte(input [7:0] data, input bit check_ack = 1);
        integer i;
        for (i = 7; i >= 0; i--) begin
            drive_sda(data[i]);
            scl_pulse(1);
        end
        // Release SDA for ack
        release_sda;
        scl_pulse(1);
        if (check_ack) begin
            // Sample ack during high SCL, after DUT has time to drive
            @(posedge scl);
            #(SAMPLE_DELAY);
            if (sda_in !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Expected ACK not received"); end
            end
            @(negedge scl);
        end
    endtask

    // Task to read a byte and send ack/nack
    task automatic read_byte(output [7:0] data, input bit send_ack = 1);
        integer i;
        release_sda;
        for (i = 7; i >= 0; i--) begin
            @(posedge scl);
            #(SAMPLE_DELAY);
            data[i] = sda_in;
            @(negedge scl);
        end
        // Send ack or nack
        if (send_ack)
            drive_sda(1'b0);
        else
            drive_sda(1'b1);
        scl_pulse(1);
        release_sda;
    endtask

    // Task to write a byte to a memory address
    task automatic write_mem(input [7:0] addr, input [7:0] data);
        i2c_start;
        // Send device address + write (0)
        send_byte({I2C_ADR, 1'b0});
        // Send memory address
        send_byte(addr);
        // Send data
        send_byte(data);
        i2c_stop;
        #(CLK_PERIOD * 2); // Wait for stop to be processed and DUT to return to idle
    endtask

    // Task to read a byte from a memory address using repeated start
    task automatic read_mem_repeated_start(input [7:0] addr, output [7:0] data, input bit send_ack = 1);
        i2c_start;
        // Send device address + write (0) to set memory address
        send_byte({I2C_ADR, 1'b0});
        // Send memory address
        send_byte(addr);
        // Repeated start (no stop)
        scl = 1'b1;
        drive_sda(1'b1);
        #(CLK_PERIOD/4);
        drive_sda(1'b0);
        #(CLK_PERIOD/4);
        scl = 1'b0;
        #(CLK_PERIOD/4);
        // Send device address + read (1)
        send_byte({I2C_ADR, 1'b1});
        // Read data
        read_byte(data, send_ack);
        i2c_stop;
        #(CLK_PERIOD * 2);
    endtask

    // Task to read a byte from current address (no address set)
    task automatic read_current_address(output [7:0] data, input bit send_ack = 1);
        i2c_start;
        // Send device address + read (1)
        send_byte({I2C_ADR, 1'b1});
        // Read data
        read_byte(data, send_ack);
        i2c_stop;
        #(CLK_PERIOD * 2);
    endtask

    // Expected memory model
    reg [7:0] exp_mem [0:3];

    // Initialize
    initial begin
        sda_drv = 1'b1;
        sda_drv_en = 1'b0;
        scl = 1'b1;
        #(CLK_PERIOD * 2);

        $display("Starting REQ_READ_DATA_SHIFT_OUT tests...");

        // Test 1: read_data_shift
        // Verify that during a read operation, the module shifts out data from mem_do
        // on each SCL cycle.
        begin
            reg [7:0] read_data;
            reg [7:0] expected_data;
            integer i;
            reg [7:0] captured_bits;

            $display("Test 1: read_data_shift");

            // Initialize memory with known pattern
            write_mem(8'h00, 8'hA5);
            write_mem(8'h01, 8'h5A);
            write_mem(8'h02, 8'hFF);
            write_mem(8'h03, 8'h00);
            exp_mem[0] = 8'hA5;
            exp_mem[1] = 8'h5A;
            exp_mem[2] = 8'hFF;
            exp_mem[3] = 8'h00;

            // Read from address 0 using repeated start
            i2c_start;
            send_byte({I2C_ADR, 1'b0}); // write device address
            send_byte(8'h00); // memory address 0
            // Repeated start
            scl = 1'b1;
            drive_sda(1'b1);
            #(CLK_PERIOD/4);
            drive_sda(1'b0);
            #(CLK_PERIOD/4);
            scl = 1'b0;
            #(CLK_PERIOD/4);
            send_byte({I2C_ADR, 1'b1}); // read device address

            // Now capture bits as they are shifted out
            expected_data = exp_mem[0];
            captured_bits = 8'h00;
            release_sda;
            for (i = 7; i >= 0; i--) begin
                @(posedge scl);
                #(SAMPLE_DELAY);
                captured_bits[i] = sda_in;
                @(negedge scl);
            end

            if (captured_bits !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] read_data_shift: Expected %h, got %h",
                       expected_data, captured_bits); end
            end

            // Send ack and stop
            drive_sda(1'b0);
            scl_pulse(1);
            release_sda;
            i2c_stop;
            #(CLK_PERIOD * 2);

            $display("  read_data_shift passed");
        end

        // Test 2: read_data_complete_valid
        // Verify that after a complete byte read, if memory address is still within
        // valid range (0-3), the module transitions to data_ack and acknowledges.
        begin
            reg [7:0] read_data;
            reg [7:0] expected_data;

            $display("Test 2: read_data_complete_valid");

            // Initialize memory
            write_mem(8'h00, 8'h12);
            write_mem(8'h01, 8'h34);
            write_mem(8'h02, 8'h56);
            write_mem(8'h03, 8'h78);
            exp_mem[0] = 8'h12;
            exp_mem[1] = 8'h34;
            exp_mem[2] = 8'h56;
            exp_mem[3] = 8'h78;

            // Read from address 0, should get data and ack
            read_mem_repeated_start(8'h00, read_data, 1); // send ack
            expected_data = exp_mem[0];
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] read_data_complete_valid: Expected %h, got %h",
                       expected_data, read_data); end
            end

            // Read from address 1, should get data and ack
            read_mem_repeated_start(8'h01, read_data, 1);
            expected_data = exp_mem[1];
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] read_data_complete_valid addr1: Expected %h, got %h",
                       expected_data, read_data); end
            end

            // Read from address 2, should get data and ack
            read_mem_repeated_start(8'h02, read_data, 1);
            expected_data = exp_mem[2];
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] read_data_complete_valid addr2: Expected %h, got %h",
                       expected_data, read_data); end
            end

            // Read from address 3, should get data and ack
            read_mem_repeated_start(8'h03, read_data, 1);
            expected_data = exp_mem[3];
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] read_data_complete_valid addr3: Expected %h, got %h",
                       expected_data, read_data); end
            end

            $display("  read_data_complete_valid passed");
        end

        // Test 3: read_data_complete_invalid
        // Verify that after a complete byte read, if memory address is outside
        // valid range (>=4), the module does NOT acknowledge (NACK).
        begin
            reg [7:0] read_data;
            reg ack_received;
            integer i;

            $display("Test 3: read_data_complete_invalid");

            // Initialize memory
            write_mem(8'h00, 8'hAA);
            write_mem(8'h01, 8'hBB);
            write_mem(8'h02, 8'hCC);
            write_mem(8'h03, 8'hDD);
            exp_mem[0] = 8'hAA;
            exp_mem[1] = 8'hBB;
            exp_mem[2] = 8'hCC;
            exp_mem[3] = 8'hDD;

            // First, read from address 3 with ACK to increment address to 4
            read_mem_repeated_start(8'h03, read_data, 1); // send ack, address becomes 4
            if (read_data !== exp_mem[3]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] read_data_complete_invalid setup: Expected %h, got %h",
                       exp_mem[3], read_data); end
            end

            // Now read from current address (which should be 4, invalid)
            // The DUT should NACK because address is out of range
            i2c_start;
            send_byte({I2C_ADR, 1'b1}); // read device address

            // Read byte
            release_sda;
            for (i = 7; i >= 0; i--) begin
                @(posedge scl);
                #(SAMPLE_DELAY);
                read_data[i] = sda_in;
                @(negedge scl);
            end

            // Check for NACK (SDA high during ack bit)
            release_sda;
            @(posedge scl);
            #(SAMPLE_DELAY);
            ack_received = (sda_in === 1'b0);
            @(negedge scl);

            if (ack_received) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] read_data_complete_invalid: Expected NACK but got ACK"); end
            end

            // Send NACK from master as well and stop
            drive_sda(1'b1);
            scl_pulse(1);
            release_sda;
            i2c_stop;
            #(CLK_PERIOD * 2);

            $display("  read_data_complete_invalid passed");
        end

        // Test 4: Verify memory address increment after each byte read
        begin
            reg [7:0] read_data;
            reg [7:0] expected_data;

            $display("Test 4: Memory address increment after read");

            // Initialize memory
            write_mem(8'h00, 8'h11);
            write_mem(8'h01, 8'h22);
            write_mem(8'h02, 8'h33);
            write_mem(8'h03, 8'h44);
            exp_mem[0] = 8'h11;
            exp_mem[1] = 8'h22;
            exp_mem[2] = 8'h33;
            exp_mem[3] = 8'h44;

            // Set address to 0 and read multiple bytes sequentially with ACK
            i2c_start;
            send_byte({I2C_ADR, 1'b0});
            send_byte(8'h00);
            // Repeated start
            scl = 1'b1;
            drive_sda(1'b1);
            #(CLK_PERIOD/4);
            drive_sda(1'b0);
            #(CLK_PERIOD/4);
            scl = 1'b0;
            #(CLK_PERIOD/4);
            send_byte({I2C_ADR, 1'b1});

            // First byte from addr 0
            read_byte(read_data, 1); // ACK
            expected_data = exp_mem[0];
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] addr increment byte0: Expected %h, got %h",
                       expected_data, read_data); end
            end

            // Second byte from addr 1 (should be auto-incremented)
            read_byte(read_data, 1); // ACK
            expected_data = exp_mem[1];
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] addr increment byte1: Expected %h, got %h",
                       expected_data, read_data); end
            end

            // Third byte from addr 2
            read_byte(read_data, 1); // ACK
            expected_data = exp_mem[2];
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] addr increment byte2: Expected %h, got %h",
                       expected_data, read_data); end
            end

            // Fourth byte from addr 3
            read_byte(read_data, 0); // NACK to stop
            expected_data = exp_mem[3];
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] addr increment byte3: Expected %h, got %h",
                       expected_data, read_data); end
            end

            i2c_stop;
            #(CLK_PERIOD * 2);

            $display("  Memory address increment after read passed");
        end

        // Test 5: Verify data shift out timing (data stable before SCL rising edge)
        begin
            reg [7:0] read_data;
            reg [7:0] expected_data;
            integer i;
            reg data_stable;

            $display("Test 5: Data shift out timing");

            // Initialize memory
            write_mem(8'h00, 8'h96);
            exp_mem[0] = 8'h96;

            // Read from address 0 using repeated start
            i2c_start;
            send_byte({I2C_ADR, 1'b0});
            send_byte(8'h00);
            // Repeated start
            scl = 1'b1;
            drive_sda(1'b1);
            #(CLK_PERIOD/4);
            drive_sda(1'b0);
            #(CLK_PERIOD/4);
            scl = 1'b0;
            #(CLK_PERIOD/4);
            send_byte({I2C_ADR, 1'b1});

            // Check data stability before each SCL rising edge
            expected_data = exp_mem[0];
            release_sda;
            for (i = 7; i >= 0; i--) begin
                // Sample just before rising edge
                @(negedge scl);
                #(CLK_PERIOD/2 - 10); // Move to just before rising edge
                data_stable = (sda_in === expected_data[i]);
                if (!data_stable) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Data not stable before SCL rising edge, bit %d: expected %b, got %b",
                           i, expected_data[i], sda_in); end
                end
                @(posedge scl);
                #(SAMPLE_DELAY);
                read_data[i] = sda_in;
            end

            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Timing test data mismatch: Expected %h, got %h",
                       expected_data, read_data); end
            end

            // Send ack and stop
            drive_sda(1'b0);
            scl_pulse(1);
            release_sda;
            i2c_stop;
            #(CLK_PERIOD * 2);

            $display("  Data shift out timing passed");
        end

        // Test 6: Verify state transition to data_ack after complete byte
        begin
            reg [7:0] read_data;
            reg ack_observed;
            integer i;

            $display("Test 6: State transition to data_ack after complete byte");

            // Initialize memory
            write_mem(8'h00, 8'h55);
            exp_mem[0] = 8'h55;

            // Read from address 0
            i2c_start;
            send_byte({I2C_ADR, 1'b0});
            send_byte(8'h00);
            // Repeated start
            scl = 1'b1;
            drive_sda(1'b1);
            #(CLK_PERIOD/4);
            drive_sda(1'b0);
            #(CLK_PERIOD/4);
            scl = 1'b0;
            #(CLK_PERIOD/4);
            send_byte({I2C_ADR, 1'b1});

            // Read 8 bits
            release_sda;
            for (i = 7; i >= 0; i--) begin
                @(posedge scl);
                #(SAMPLE_DELAY);
                read_data[i] = sda_in;
                @(negedge scl);
            end

            if (read_data !== exp_mem[0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] State transition test data: Expected %h, got %h",
                       exp_mem[0], read_data); end
            end

            // After 8 bits, DUT should transition to data_ack and drive ACK (SDA low)
            release_sda;
            @(posedge scl);
            #(SAMPLE_DELAY);
            ack_observed = (sda_in === 1'b0);
            @(negedge scl);

            if (!ack_observed) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] DUT did not transition to data_ack and drive ACK after complete byte"); end
            end

            // Send ACK from master and stop
            drive_sda(1'b0);
            scl_pulse(1);
            release_sda;
            i2c_stop;
            #(CLK_PERIOD * 2);

            $display("  State transition to data_ack passed");
        end

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_READ_DATA_SHIFT_OUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_SDA_OUTPUT_CONTROL =====
module tb_REQ_SDA_OUTPUT_CONTROL;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal DUT signal access (for checking sda_o)
    wire sda_o_internal;
    assign sda_o_internal = tb_REQ_SDA_OUTPUT_CONTROL.dut.sda_o;

    // Pull-up resistor model for SDA line
    reg tb_sda_drive;
    reg tb_sda_value;
    assign sda = tb_sda_drive ? tb_sda_value : 1'bz;
    pullup(sda);

    // Instantiate DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    localparam CLK_PERIOD = 100;
    integer i;

    // Task to generate SCL pulses
    task scl_pulse;
        input integer num_pulses;
        integer j;
        begin
            for (j = 0; j < num_pulses; j = j + 1) begin
                #(CLK_PERIOD/2) scl = 1'b1;
                #(CLK_PERIOD/2) scl = 1'b0;
            end
        end
    endtask

    // Task to generate start condition
    task start_condition;
        begin
            scl = 1'b1;
            tb_sda_drive = 1'b1;
            tb_sda_value = 1'b1;
            #(CLK_PERIOD/2);
            tb_sda_value = 1'b0;
            #(CLK_PERIOD/2);
            scl = 1'b0;
            #(CLK_PERIOD/2);
        end
    endtask

    // Task to generate stop condition
    task stop_condition;
        begin
            scl = 1'b0;
            tb_sda_drive = 1'b1;
            tb_sda_value = 1'b0;
            #(CLK_PERIOD/2);
            scl = 1'b1;
            #(CLK_PERIOD/2);
            tb_sda_value = 1'b1;
            #(CLK_PERIOD/2);
            scl = 1'b0;
            tb_sda_drive = 1'b0;
            #(CLK_PERIOD/2);
        end
    endtask

    // Task to send a byte (MSB first) and optionally check ack
    task send_byte;
        input [7:0] data;
        input check_ack;
        integer k;
        begin
            for (k = 7; k >= 0; k = k - 1) begin
                tb_sda_drive = 1'b1;
                tb_sda_value = data[k];
                scl_pulse(1);
            end
            tb_sda_drive = 1'b0;
            scl_pulse(1);
            if (check_ack) begin
                #1;
                if (sda !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Expected ACK (SDA low) but got %b", sda); end
                end
            end
        end
    endtask

    // Task to read a byte from DUT (master reads)
    task read_byte;
        output [7:0] data;
        input send_ack;
        integer k;
        begin
            data = 8'h00;
            for (k = 7; k >= 0; k = k - 1) begin
                tb_sda_drive = 1'b0;
                #(CLK_PERIOD/2) scl = 1'b1;
                #(CLK_PERIOD/4);
                data[k] = sda;
                #(CLK_PERIOD/4);
                scl = 1'b0;
                #(CLK_PERIOD/2);
            end
            tb_sda_drive = 1'b1;
            tb_sda_value = send_ack ? 1'b0 : 1'b1;
            scl_pulse(1);
            tb_sda_drive = 1'b0;
        end
    endtask

    // Task to perform a write transaction to a specific memory address
    task write_mem;
        input [7:0] mem_addr;
        input [7:0] data;
        begin
            start_condition();
            send_byte({I2C_ADR, 1'b0}, 1);
            send_byte(mem_addr, 1);
            send_byte(data, 1);
            stop_condition();
        end
    endtask

    // Task to perform a read transaction from a specific memory address
    task read_mem;
        input [7:0] mem_addr;
        output [7:0] data;
        begin
            start_condition();
            send_byte({I2C_ADR, 1'b0}, 1);
            send_byte(mem_addr, 1);
            stop_condition();
            start_condition();
            send_byte({I2C_ADR, 1'b1}, 1);
            read_byte(data, 0);
            stop_condition();
        end
    endtask

    // Main test sequence
    initial begin
        // Declare all local variables at the top
        reg [7:0] addr_byte;
        reg [7:0] read_data;
        reg expected_bit;
        integer bit_idx;

        // Initialize signals
        scl = 1'b0;
        tb_sda_drive = 1'b0;
        tb_sda_value = 1'b0;

        #100;

        // ------------------------------------------------------------
        // Test 1: SDA driven low when sda_o is 0 (ACK scenario)
        // ------------------------------------------------------------
        $display("Test 1: SDA driven low during ACK");

        write_mem(8'h00, 8'hAA);

        start_condition();
        addr_byte = {I2C_ADR, 1'b0};
        for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
            tb_sda_drive = 1'b1;
            tb_sda_value = addr_byte[bit_idx];
            scl_pulse(1);
        end
        tb_sda_drive = 1'b0;
        #(CLK_PERIOD/2) scl = 1'b1;
        #(CLK_PERIOD/4);
        if (sda_o_internal !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o expected 0 during ACK, got %b", sda_o_internal); end
        end
        if (sda !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA expected low during ACK, got %b", sda); end
        end
        #(CLK_PERIOD/4);
        scl = 1'b0;
        #(CLK_PERIOD/2);

        send_byte(8'h00, 1);
        send_byte(8'h00, 1);
        stop_condition();

        $display("Test 1 PASSED");

        // ------------------------------------------------------------
        // Test 2: SDA released (high-impedance) when sda_o is 1
        // ------------------------------------------------------------
        $display("Test 2: SDA released when sda_o is 1");

        stop_condition();
        #100;

        if (sda_o_internal !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o expected 1 in idle, got %b", sda_o_internal); end
        end

        tb_sda_drive = 1'b1;
        tb_sda_value = 1'b1;
        #10;
        if (sda !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA expected high when sda_o=1 and external drive high, got %b", sda); end
        end

        tb_sda_value = 1'b0;
        #10;
        if (sda !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA expected low when sda_o=1 and external drive low, got %b", sda); end
        end

        tb_sda_drive = 1'b0;
        #10;
        if (sda !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA expected high (pull-up) when sda_o=1 and no drive, got %b", sda); end
        end

        $display("Test 2 PASSED");

        // ------------------------------------------------------------
        // Test 3: SDA driven low during data transmission (read operation)
        // ------------------------------------------------------------
        $display("Test 3: SDA driven low during data read (sending 0 bits)");

        write_mem(8'h01, 8'h55);

        start_condition();
        send_byte({I2C_ADR, 1'b0}, 1);
        send_byte(8'h01, 1);
        stop_condition();
        start_condition();
        send_byte({I2C_ADR, 1'b1}, 1);

        for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
            tb_sda_drive = 1'b0;
            #(CLK_PERIOD/2) scl = 1'b1;
            #(CLK_PERIOD/4);
            expected_bit = (8'h55 >> bit_idx) & 1'b1;
            if (sda_o_internal !== expected_bit) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o expected %b for data bit %d, got %b", expected_bit, 7-bit_idx, sda_o_internal); end
            end
            if (sda !== expected_bit) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA expected %b for data bit %d, got %b", expected_bit, 7-bit_idx, sda); end
            end
            #(CLK_PERIOD/4);
            scl = 1'b0;
            #(CLK_PERIOD/2);
        end

        tb_sda_drive = 1'b1;
        tb_sda_value = 1'b1;
        scl_pulse(1);
        tb_sda_drive = 1'b0;

        stop_condition();

        $display("Test 3 PASSED");

        // ------------------------------------------------------------
        // Test 4: SDA released during address reception (sda_o=1)
        // ------------------------------------------------------------
        $display("Test 4: SDA released during address reception");

        start_condition();
        addr_byte = {I2C_ADR, 1'b0};
        for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
            tb_sda_drive = 1'b1;
            tb_sda_value = addr_byte[bit_idx];
            #(CLK_PERIOD/2) scl = 1'b1;
            #(CLK_PERIOD/4);
            if (sda_o_internal !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o expected 1 during address reception, got %b", sda_o_internal); end
            end
            if (sda !== tb_sda_value) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA expected %b during address reception, got %b", tb_sda_value, sda); end
            end
            #(CLK_PERIOD/4);
            scl = 1'b0;
            #(CLK_PERIOD/2);
        end

        tb_sda_drive = 1'b0;
        #(CLK_PERIOD/2) scl = 1'b1;
        #(CLK_PERIOD/4);
        if (sda_o_internal !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o expected 0 during ACK, got %b", sda_o_internal); end
        end
        #(CLK_PERIOD/4);
        scl = 1'b0;
        #(CLK_PERIOD/2);

        send_byte(8'h00, 1);
        send_byte(8'h00, 1);
        stop_condition();

        $display("Test 4 PASSED");

        // ------------------------------------------------------------
        // Test 5: SDA driven low for multiple ACKs in a row
        // ------------------------------------------------------------
        $display("Test 5: Multiple ACKs");

        start_condition();
        send_byte({I2C_ADR, 1'b0}, 1);
        send_byte(8'h02, 1);
        send_byte(8'hAA, 1);
        stop_condition();

        $display("Test 5 PASSED");

        // ------------------------------------------------------------
        // Test 6: SDA release after ACK (sda_o goes back to 1)
        // ------------------------------------------------------------
        $display("Test 6: SDA release after ACK");

        start_condition();
        addr_byte = {I2C_ADR, 1'b0};
        for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
            tb_sda_drive = 1'b1;
            tb_sda_value = addr_byte[bit_idx];
            scl_pulse(1);
        end
        tb_sda_drive = 1'b0;
        scl_pulse(1);
        #10;
        if (sda_o_internal !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o expected 1 after ACK, got %b", sda_o_internal); end
        end
        send_byte(8'h00, 1);
        send_byte(8'h00, 1);
        stop_condition();

        $display("Test 6 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_SDA_OUTPUT_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module i2c_slave_model_combined_tb;
    tb_REQ_RESET_ON_START_STOP u_REQ_RESET_ON_START_STOP();
    tb_REQ_SLAVE_ACK_STATE u_REQ_SLAVE_ACK_STATE();
    tb_REQ_READ_DATA_SHIFT_OUT u_REQ_READ_DATA_SHIFT_OUT();
    tb_REQ_SDA_OUTPUT_CONTROL u_REQ_SDA_OUTPUT_CONTROL();

    initial begin
        wait (u_REQ_RESET_ON_START_STOP.__req_done && u_REQ_SLAVE_ACK_STATE.__req_done && u_REQ_READ_DATA_SHIFT_OUT.__req_done && u_REQ_SDA_OUTPUT_CONTROL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
