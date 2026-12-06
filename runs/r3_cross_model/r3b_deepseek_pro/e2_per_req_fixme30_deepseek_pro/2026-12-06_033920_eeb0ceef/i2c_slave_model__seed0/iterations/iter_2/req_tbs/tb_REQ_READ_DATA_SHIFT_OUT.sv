`timescale 1ns / 1ps

module tb_REQ_READ_DATA_SHIFT_OUT;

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
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Expected ACK not received");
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
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] read_data_shift: Expected %h, got %h",
                       expected_data, captured_bits);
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
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] read_data_complete_valid: Expected %h, got %h",
                       expected_data, read_data);
            end

            // Read from address 1, should get data and ack
            read_mem_repeated_start(8'h01, read_data, 1);
            expected_data = exp_mem[1];
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] read_data_complete_valid addr1: Expected %h, got %h",
                       expected_data, read_data);
            end

            // Read from address 2, should get data and ack
            read_mem_repeated_start(8'h02, read_data, 1);
            expected_data = exp_mem[2];
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] read_data_complete_valid addr2: Expected %h, got %h",
                       expected_data, read_data);
            end

            // Read from address 3, should get data and ack
            read_mem_repeated_start(8'h03, read_data, 1);
            expected_data = exp_mem[3];
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] read_data_complete_valid addr3: Expected %h, got %h",
                       expected_data, read_data);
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
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] read_data_complete_invalid setup: Expected %h, got %h",
                       exp_mem[3], read_data);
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
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] read_data_complete_invalid: Expected NACK but got ACK");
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
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] addr increment byte0: Expected %h, got %h",
                       expected_data, read_data);
            end

            // Second byte from addr 1 (should be auto-incremented)
            read_byte(read_data, 1); // ACK
            expected_data = exp_mem[1];
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] addr increment byte1: Expected %h, got %h",
                       expected_data, read_data);
            end

            // Third byte from addr 2
            read_byte(read_data, 1); // ACK
            expected_data = exp_mem[2];
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] addr increment byte2: Expected %h, got %h",
                       expected_data, read_data);
            end

            // Fourth byte from addr 3
            read_byte(read_data, 0); // NACK to stop
            expected_data = exp_mem[3];
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] addr increment byte3: Expected %h, got %h",
                       expected_data, read_data);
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
                    $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Data not stable before SCL rising edge, bit %d: expected %b, got %b",
                           i, expected_data[i], sda_in);
                end
                @(posedge scl);
                #(SAMPLE_DELAY);
                read_data[i] = sda_in;
            end

            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Timing test data mismatch: Expected %h, got %h",
                       expected_data, read_data);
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
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] State transition test data: Expected %h, got %h",
                       exp_mem[0], read_data);
            end

            // After 8 bits, DUT should transition to data_ack and drive ACK (SDA low)
            release_sda;
            @(posedge scl);
            #(SAMPLE_DELAY);
            ack_observed = (sda_in === 1'b0);
            @(negedge scl);

            if (!ack_observed) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] DUT did not transition to data_ack and drive ACK after complete byte");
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
        $finish;
    end

endmodule
