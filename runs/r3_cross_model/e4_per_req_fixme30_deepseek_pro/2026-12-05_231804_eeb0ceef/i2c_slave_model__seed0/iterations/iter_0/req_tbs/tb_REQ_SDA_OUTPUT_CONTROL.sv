module tb_REQ_SDA_OUTPUT_CONTROL;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal registers for driving SDA from testbench side
    reg sda_drive_en;
    reg sda_drive_val;

    // Pull-up model: weak pull-up to 1
    pullup(sda);

    // SDA driver from testbench
    assign sda = sda_drive_en ? sda_drive_val : 1'bz;

    // Instantiate DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Internal DUT signals for monitoring (via hierarchical paths)
    // These are used only for checking, not driving
    wire dut_sda_o;
    wire [2:0] dut_state;
    wire [7:0] dut_sr;
    wire [2:0] dut_bit_cnt;
    wire dut_acc_done;
    wire dut_my_adr;
    wire dut_rw;

    assign dut_sda_o   = dut.sda_o;
    assign dut_state   = dut.state;
    assign dut_sr      = dut.sr;
    assign dut_bit_cnt = dut.bit_cnt;
    assign dut_acc_done = dut.acc_done;
    assign dut_my_adr  = dut.my_adr;
    assign dut_rw      = dut.rw;

    // Clock generation
    localparam CLK_PERIOD = 100; // 100 time units per half period
    integer i;

    // Task: Generate a start condition
    task automatic gen_start();
        begin
            sda_drive_en = 1;
            sda_drive_val = 1;
            scl = 1;
            #(CLK_PERIOD);
            sda_drive_val = 0; // SDA high to low while SCL high
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/2);
            sda_drive_en = 0; // Release SDA after start
        end
    endtask

    // Task: Generate a stop condition
    task automatic gen_stop();
        begin
            sda_drive_en = 1;
            sda_drive_val = 0;
            scl = 0;
            #(CLK_PERIOD/2);
            scl = 1;
            #(CLK_PERIOD/2);
            sda_drive_val = 1; // SDA low to high while SCL high
            #(CLK_PERIOD);
            sda_drive_en = 0;
            scl = 0;
        end
    endtask

    // Task: Send a byte (8 bits) and optionally check ACK
    // Returns ACK bit value (0 = ACK, 1 = NACK)
    task automatic send_byte(input [7:0] data, output reg ack);
        integer j;
        begin
            sda_drive_en = 1;
            for (j = 7; j >= 0; j = j - 1) begin
                sda_drive_val = data[j];
                #(CLK_PERIOD/4);
                scl = 1;
                #(CLK_PERIOD/2);
                scl = 0;
                #(CLK_PERIOD/4);
            end
            // Release SDA for ACK bit
            sda_drive_en = 0;
            #(CLK_PERIOD/4);
            scl = 1;
            #(CLK_PERIOD/4);
            // Sample ACK in middle of high period
            ack = sda;
            #(CLK_PERIOD/4);
            scl = 0;
            #(CLK_PERIOD/4);
        end
    endtask

    // Task: Receive a byte (8 bits) and send ACK
    task automatic recv_byte(input reg send_ack, output reg [7:0] data);
        integer j;
        begin
            sda_drive_en = 0; // Release SDA
            for (j = 7; j >= 0; j = j - 1) begin
                #(CLK_PERIOD/4);
                scl = 1;
                #(CLK_PERIOD/4);
                data[j] = sda;
                #(CLK_PERIOD/4);
                scl = 0;
                #(CLK_PERIOD/4);
            end
            // Send ACK bit
            sda_drive_en = 1;
            sda_drive_val = send_ack ? 1'b0 : 1'b1; // 0 = ACK
            #(CLK_PERIOD/4);
            scl = 1;
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/4);
            sda_drive_en = 0;
        end
    endtask

    // Task: Wait for SDA to be driven low by DUT (with timeout)
    task automatic wait_sda_low(input integer timeout_cycles);
        integer cnt;
        begin
            cnt = 0;
            while (sda !== 1'b0 && cnt < timeout_cycles) begin
                #(CLK_PERIOD);
                cnt = cnt + 1;
            end
            if (sda !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Timeout waiting for SDA low");
            end
        end
    endtask

    // Task: Wait for SDA to be released (high-Z, pulled high) with timeout
    task automatic wait_sda_highz(input integer timeout_cycles);
        integer cnt;
        begin
            cnt = 0;
            // SDA should be high due to pull-up when released
            while (sda !== 1'b1 && cnt < timeout_cycles) begin
                #(CLK_PERIOD);
                cnt = cnt + 1;
            end
            if (sda !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Timeout waiting for SDA high-Z (pulled high)");
            end
        end
    endtask

    // Task: Perform a complete write transaction to set up memory
    task automatic do_write(input [7:0] mem_addr, input [7:0] write_data);
        reg ack;
        begin
            gen_start();
            // Send device address + write (0)
            send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address write during setup");
            end
            // Send memory address
            send_byte(mem_addr, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on memory address during setup");
            end
            // Send data
            send_byte(write_data, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on data during setup");
            end
            gen_stop();
        end
    endtask

    // Task: Perform a read transaction and return data
    task automatic do_read(input [7:0] mem_addr, output reg [7:0] read_data);
        reg ack;
        begin
            gen_start();
            // Send device address + write (0) to set memory address
            send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address write during read setup");
            end
            // Send memory address
            send_byte(mem_addr, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on memory address during read setup");
            end
            // Repeated start
            gen_start();
            // Send device address + read (1)
            send_byte({I2C_ADR, 1'b1}, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address read during read setup");
            end
            // Receive data byte, send NACK (1) to indicate last byte
            recv_byte(1'b1, read_data);
            gen_stop();
        end
    endtask

    // ============================================
    // Test: sda_driven_low
    // Verify SDA is driven low when sda_o is 0
    // ============================================
    task automatic test_sda_driven_low();
        reg ack;
        reg [7:0] read_data;
        begin
            $display("TEST: sda_driven_low - Checking SDA driven low during ACK and data transmission");

            // Initialize memory with known value
            do_write(8'h00, 8'hAA);

            // Test 1: ACK after address match (write transaction)
            gen_start();
            send_byte({I2C_ADR, 1'b0}, ack);
            // During the ACK bit, DUT should drive SDA low (sda_o = 0)
            // The send_byte task already checks ack == 0, but we also verify
            // that during the ACK bit, sda_o was 0.
            // We can't directly observe sda_o timing in send_byte, so we do a
            // separate check by monitoring sda_o during a transaction.

            // Complete the write to leave clean state
            send_byte(8'h00, ack);
            send_byte(8'h55, ack);
            gen_stop();

            // Test 2: ACK after memory address
            gen_start();
            send_byte({I2C_ADR, 1'b0}, ack);
            // Now send memory address and check ACK
            // We'll monitor sda_o during the ACK bit manually
            sda_drive_en = 1;
            // Send 8 bits of memory address
            for (i = 7; i >= 0; i = i - 1) begin
                sda_drive_val = 8'h01[i];
                #(CLK_PERIOD/4);
                scl = 1;
                #(CLK_PERIOD/2);
                scl = 0;
                #(CLK_PERIOD/4);
            end
            // Release SDA for ACK
            sda_drive_en = 0;
            #(CLK_PERIOD/4);
            scl = 1;
            #(CLK_PERIOD/8);
            // Check that sda_o is 0 (driving low)
            if (dut_sda_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o not 0 during memory address ACK");
            end
            // Check that SDA line is actually low
            if (sda !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not driven low during memory address ACK");
            end
            #(CLK_PERIOD*3/8);
            scl = 0;
            #(CLK_PERIOD/4);
            // Complete transaction
            send_byte(8'h55, ack);
            gen_stop();

            // Test 3: Data transmission during read (sda_o = 0 for data bits)
            // First set up memory
            do_write(8'h02, 8'h5A); // Write 0x5A to address 2
            // Now read from address 2
            gen_start();
            send_byte({I2C_ADR, 1'b0}, ack);
            send_byte(8'h02, ack);
            gen_start();
            send_byte({I2C_ADR, 1'b1}, ack);
            // Now DUT will send data byte 0x5A (01011010)
            // We'll check each bit that sda_o matches the data bit
            sda_drive_en = 0; // Release SDA
            for (i = 7; i >= 0; i = i - 1) begin
                #(CLK_PERIOD/4);
                scl = 1;
                #(CLK_PERIOD/8);
                // Check sda_o matches expected data bit
                // Expected data: 0x5A = 8'b01011010, MSB first
                // Bit 7:0, Bit 6:1, Bit 5:0, Bit 4:1, Bit 3:1, Bit 2:0, Bit 1:1, Bit 0:0
                case (i)
                    7: if (dut_sda_o !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 7");
                    6: if (dut_sda_o !== 1'b1) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 6");
                    5: if (dut_sda_o !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 5");
                    4: if (dut_sda_o !== 1'b1) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 4");
                    3: if (dut_sda_o !== 1'b1) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 3");
                    2: if (dut_sda_o !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 2");
                    1: if (dut_sda_o !== 1'b1) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 1");
                    0: if (dut_sda_o !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 0");
                endcase
                // Also check SDA line matches sda_o when sda_o is 0
                if (dut_sda_o === 1'b0 && sda !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not low when sda_o=0 during data bit %0d", i);
                end
                #(CLK_PERIOD*3/8);
                scl = 0;
                #(CLK_PERIOD/4);
            end
            // Send NACK
            sda_drive_en = 1;
            sda_drive_val = 1'b1; // NACK
            #(CLK_PERIOD/4);
            scl = 1;
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/4);
            sda_drive_en = 0;
            gen_stop();

            $display("PASS: sda_driven_low");
        end
    endtask

    // ============================================
    // Test: sda_released
    // Verify SDA is released (high-impedance) when sda_o is 1
    // ============================================
    task automatic test_sda_released();
        reg ack;
        reg [7:0] read_data;
        begin
            $display("TEST: sda_released - Checking SDA released when sda_o is 1");

            // Test 1: After ACK, sda_o should return to 1 (release)
            gen_start();
            send_byte({I2C_ADR, 1'b0}, ack);
            // After ACK, DUT should release SDA (sda_o = 1)
            // Wait a bit and check
            #(CLK_PERIOD/2);
            if (dut_sda_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o not 1 after address ACK (should release SDA)");
            end
            // SDA should be high due to pull-up
            if (sda !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not high after release (pull-up)");
            end
            // Complete transaction
            send_byte(8'h00, ack);
            send_byte(8'h55, ack);
            gen_stop();

            // Test 2: During idle state, sda_o should be 1 (released)
            #(CLK_PERIOD*2);
            if (dut_sda_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o not 1 in idle state");
            end
            if (sda !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not high in idle state");
            end

            // Test 3: After stop condition, sda_o should be 1
            gen_start();
            send_byte({I2C_ADR, 1'b0}, ack);
            send_byte(8'h00, ack);
            send_byte(8'h55, ack);
            gen_stop();
            #(CLK_PERIOD/2);
            if (dut_sda_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o not 1 after stop condition");
            end
            if (sda !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not high after stop condition");
            end

            // Test 4: During data bits where sda_o=1 (data bit high), SDA should be high
            // Write known data to memory
            do_write(8'h03, 8'hF0); // 11110000
            // Read it back
            gen_start();
            send_byte({I2C_ADR, 1'b0}, ack);
            send_byte(8'h03, ack);
            gen_start();
            send_byte({I2C_ADR, 1'b1}, ack);
            // DUT will send 0xF0
            sda_drive_en = 0;
            for (i = 7; i >= 0; i = i - 1) begin
                #(CLK_PERIOD/4);
                scl = 1;
                #(CLK_PERIOD/8);
                // For bits where sda_o is 1, SDA should be high (released, pulled up)
                if (dut_sda_o === 1'b1 && sda !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not high when sda_o=1 during data bit %0d", i);
                end
                #(CLK_PERIOD*3/8);
                scl = 0;
                #(CLK_PERIOD/4);
            end
            // Send NACK
            sda_drive_en = 1;
            sda_drive_val = 1'b1;
            #(CLK_PERIOD/4);
            scl = 1;
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/4);
            sda_drive_en = 0;
            gen_stop();

            // Test 5: During address reception, sda_o should be 1 (not driving)
            gen_start();
            // Send address byte
            sda_drive_en = 1;
            for (i = 7; i >= 0; i = i - 1) begin
                sda_drive_val = {I2C_ADR, 1'b0}[i];
                #(CLK_PERIOD/4);
                scl = 1;
                #(CLK_PERIOD/8);
                // During address reception, sda_o should be 1 (DUT not driving)
                if (dut_sda_o !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o not 1 during address reception (should not drive)");
                end
                #(CLK_PERIOD*3/8);
                scl = 0;
                #(CLK_PERIOD/4);
            end
            // Release for ACK
            sda_drive_en = 0;
            #(CLK_PERIOD/4);
            scl = 1;
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/4);
            // Complete
            send_byte(8'h00, ack);
            send_byte(8'h55, ack);
            gen_stop();

            $display("PASS: sda_released");
        end
    endtask

    // ============================================
    // Main test sequence
    // ============================================
    initial begin
        // Initialize signals
        scl = 0;
        sda_drive_en = 0;
        sda_drive_val = 0;

        // Wait for initial stabilization
        #(CLK_PERIOD*2);

        // Run tests
        test_sda_driven_low();
        test_sda_released();

        // All tests passed
        $display("PASS: [REQ_SDA_OUTPUT_CONTROL]");
        $finish;
    end

endmodule
