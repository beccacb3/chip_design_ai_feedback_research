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
    localparam CLK_PERIOD = 100;
    integer i;

    // Task: Generate a start condition
    task automatic gen_start;
        begin
            sda_drive_en = 1;
            sda_drive_val = 1;
            scl = 1;
            #(CLK_PERIOD);
            sda_drive_val = 0;
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/2);
            sda_drive_en = 0;
        end
    endtask

    // Task: Generate a stop condition
    task automatic gen_stop;
        begin
            sda_drive_en = 1;
            sda_drive_val = 0;
            scl = 0;
            #(CLK_PERIOD/2);
            scl = 1;
            #(CLK_PERIOD/2);
            sda_drive_val = 1;
            #(CLK_PERIOD);
            sda_drive_en = 0;
            scl = 0;
        end
    endtask

    // Task: Send a byte (8 bits) and optionally check ACK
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
            sda_drive_en = 0;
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
            sda_drive_val = send_ack ? 1'b0 : 1'b1;
            #(CLK_PERIOD/4);
            scl = 1;
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/4);
            sda_drive_en = 0;
        end
    endtask

    // Task: Perform a complete write transaction to set up memory
    task automatic do_write(input [7:0] mem_addr, input [7:0] write_data);
        reg ack;
        begin
            gen_start();
            send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on address write during setup");
            end
            send_byte(mem_addr, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on memory address during setup");
            end
            send_byte(write_data, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] No ACK on data during setup");
            end
            gen_stop();
        end
    endtask

    // ============================================
    // Test: sda_driven_low
    // Verify SDA is driven low when sda_o is 0
    // ============================================
    task automatic test_sda_driven_low;
        reg ack;
        reg [7:0] addr_byte;
        integer bit_idx;
        begin
            $display("TEST: sda_driven_low - Checking SDA driven low during ACK and data transmission");

            // Initialize memory with known value
            do_write(8'h00, 8'hAA);

            // Test 1: ACK after address match (write transaction)
            gen_start();
            send_byte({I2C_ADR, 1'b0}, ack);
            send_byte(8'h00, ack);
            send_byte(8'h55, ack);
            gen_stop();

            // Test 2: ACK after memory address - monitor sda_o during ACK
            gen_start();
            send_byte({I2C_ADR, 1'b0}, ack);
            // Send memory address byte manually to observe sda_o during ACK
            sda_drive_en = 1;
            addr_byte = 8'h01;
            for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                sda_drive_val = addr_byte[bit_idx];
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
            // Wait for DUT internal delays to settle
            #5;
            if (dut_sda_o !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o not 0 during memory address ACK");
            end
            if (sda !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not driven low during memory address ACK");
            end
            #(CLK_PERIOD/2 - 5);
            scl = 0;
            #(CLK_PERIOD/4);
            // Complete transaction
            send_byte(8'h55, ack);
            gen_stop();

            // Test 3: Data transmission during read (sda_o = 0 for data bits)
            do_write(8'h02, 8'h5A);
            gen_start();
            send_byte({I2C_ADR, 1'b0}, ack);
            send_byte(8'h02, ack);
            gen_start();
            send_byte({I2C_ADR, 1'b1}, ack);
            // DUT will send data byte 0x5A (01011010)
            sda_drive_en = 0;
            for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                #(CLK_PERIOD/4);
                scl = 1;
                // Wait for DUT internal delays to settle
                #5;
                // Check sda_o matches expected data bit
                case (bit_idx)
                    7: if (dut_sda_o !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 7");
                    6: if (dut_sda_o !== 1'b1) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 6");
                    5: if (dut_sda_o !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 5");
                    4: if (dut_sda_o !== 1'b1) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 4");
                    3: if (dut_sda_o !== 1'b1) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 3");
                    2: if (dut_sda_o !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 2");
                    1: if (dut_sda_o !== 1'b1) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 1");
                    0: if (dut_sda_o !== 1'b0) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o wrong for data bit 0");
                endcase
                // When sda_o is 0, SDA must be low
                if (dut_sda_o === 1'b0 && sda !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not low when sda_o=0 during data bit %0d", bit_idx);
                end
                #(CLK_PERIOD/2 - 5);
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

            $display("PASS: sda_driven_low");
        end
    endtask

    // ============================================
    // Test: sda_released
    // Verify SDA is released (high-impedance) when sda_o is 1
    // ============================================
    task automatic test_sda_released;
        reg ack;
        reg [7:0] addr_byte;
        integer bit_idx;
        begin
            $display("TEST: sda_released - Checking SDA released when sda_o is 1");

            // Test 1: After ACK, sda_o should return to 1 (release)
            gen_start();
            send_byte({I2C_ADR, 1'b0}, ack);
            // After ACK, DUT should release SDA (sda_o = 1)
            #(CLK_PERIOD/2);
            #5;
            if (dut_sda_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o not 1 after address ACK (should release SDA)");
            end
            if (sda !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not high after release (pull-up)");
            end
            send_byte(8'h00, ack);
            send_byte(8'h55, ack);
            gen_stop();

            // Test 2: During idle state, sda_o should be 1 (released)
            #(CLK_PERIOD*2);
            #5;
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
            #5;
            if (dut_sda_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o not 1 after stop condition");
            end
            if (sda !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not high after stop condition");
            end

            // Test 4: During data bits where sda_o=1, SDA should be high
            do_write(8'h03, 8'hF0);
            gen_start();
            send_byte({I2C_ADR, 1'b0}, ack);
            send_byte(8'h03, ack);
            gen_start();
            send_byte({I2C_ADR, 1'b1}, ack);
            // DUT will send 0xF0
            sda_drive_en = 0;
            for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                #(CLK_PERIOD/4);
                scl = 1;
                #5;
                if (dut_sda_o === 1'b1 && sda !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not high when sda_o=1 during data bit %0d", bit_idx);
                end
                #(CLK_PERIOD/2 - 5);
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
            sda_drive_en = 1;
            addr_byte = {I2C_ADR, 1'b0};
            for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                sda_drive_val = addr_byte[bit_idx];
                #(CLK_PERIOD/4);
                scl = 1;
                #5;
                if (dut_sda_o !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] sda_o not 1 during address reception (should not drive)");
                end
                #(CLK_PERIOD/2 - 5);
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
