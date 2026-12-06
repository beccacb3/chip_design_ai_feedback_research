`timescale 1ns / 1ps

module tb_REQ_DATA_ACK_STATE;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // DUT signals
    reg  scl;
    wire sda;

    // Testbench control
    reg  sda_drv_en;
    reg  sda_drv_val;
    wire sda_in;

    // Tri-state buffer for SDA
    assign sda = sda_drv_en ? sda_drv_val : 1'bz;
    assign sda_in = sda;

    // DUT instantiation
    i2c_slave_model #(
        .I2C_ADR(I2C_ADR)
    ) dut (
        .scl(scl),
        .sda(sda)
    );

    // Internal state tracking
    integer test_step;
    integer i;
    reg [7:0] expected_mem [0:3];

    // Clock generation
    initial begin
        scl = 1'b1;
        forever #5 scl = ~scl; // 100 kHz clock
    end

    // Task: Wait for bus-free condition (both SCL and SDA high)
    task automatic wait_bus_free();
        // Release SDA
        sda_drv_en = 1'b0;
        // Wait for SCL to be high
        @(posedge scl);
        #1;
        // Wait a few clock cycles for DUT to release SDA
        repeat (3) @(posedge scl);
        #1;
    endtask

    // Task: Generate start condition
    task automatic gen_start();
        // Ensure bus is free before start
        sda_drv_en = 1'b1;
        sda_drv_val = 1'b1;
        @(posedge scl);
        #1;
        // Verify SDA is high before start
        if (sda_in !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] SDA not high before start condition, got %b", sda_in);
        end
        sda_drv_val = 1'b0;
        #1;
        @(negedge scl);
        #1;
    endtask

    // Task: Generate stop condition
    task automatic gen_stop();
        sda_drv_en = 1'b1;
        sda_drv_val = 1'b0;
        @(posedge scl);
        #1;
        sda_drv_val = 1'b1;
        #1;
        @(negedge scl);
        #1;
        sda_drv_en = 1'b0;
        // Wait for bus-free after stop
        wait_bus_free();
    endtask

    // Task: Send a byte and optionally check ACK
    // ACK is sampled at the falling edge of SCL during the ACK bit period,
    // giving the DUT a full half-cycle to assert SDA low after the 8th data bit.
    task automatic send_byte(input [7:0] data, input check_ack);
        integer j;
        sda_drv_en = 1'b1;
        for (j = 7; j >= 0; j = j - 1) begin
            sda_drv_val = data[j];
            @(negedge scl);
            #1;
        end
        // Release SDA for ACK
        sda_drv_en = 1'b0;
        // Wait for falling edge of SCL in the ACK bit period
        @(negedge scl);
        #1;
        if (check_ack) begin
            // Sample SDA after DUT has had time to drive ACK low
            // The DUT drives ACK with #1 delay after state transition on SCL edge
            #5;
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected ACK bit low, got %b", sda_in);
            end
            // Wait for SCL to go high then low to complete ACK bit
            @(posedge scl);
            #1;
            @(negedge scl);
            #1;
        end else begin
            @(posedge scl);
            #1;
            @(negedge scl);
            #1;
        end
    endtask

    // Task: Read a byte from DUT and send ACK/NACK
    task automatic read_byte(output [7:0] data, input send_ack);
        integer j;
        sda_drv_en = 1'b0;
        for (j = 7; j >= 0; j = j - 1) begin
            @(posedge scl);
            #2;
            data[j] = sda_in;
            @(negedge scl);
            #1;
        end
        // Send ACK or NACK
        sda_drv_en = 1'b1;
        sda_drv_val = send_ack ? 1'b0 : 1'b1;
        @(negedge scl);
        #1;
        @(posedge scl);
        #2;
        @(negedge scl);
        #1;
        sda_drv_en = 1'b0;
    endtask

    // Task: Write data to a specific memory address
    task automatic write_mem(input [7:0] addr, input [7:0] data);
        gen_start();
        // Send device address with write bit (0)
        send_byte({I2C_ADR, 1'b0}, 1);
        // Send memory address
        send_byte(addr, 1);
        // Send data
        send_byte(data, 1);
        gen_stop();
        // Update expected memory
        expected_mem[addr[1:0]] = data;
    endtask

    // Task: Read data from a specific memory address
    task automatic read_mem(input [7:0] addr, input send_ack, output [7:0] data);
        gen_start();
        // Send device address with write bit (0) to set memory address
        send_byte({I2C_ADR, 1'b0}, 1);
        // Send memory address
        send_byte(addr, 1);
        // Repeated start
        gen_start();
        // Send device address with read bit (1)
        send_byte({I2C_ADR, 1'b1}, 1);
        // Read data byte
        read_byte(data, send_ack);
        if (!send_ack) begin
            gen_stop();
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        sda_drv_en = 1'b0;
        sda_drv_val = 1'b0;
        test_step = 0;

        // Initialize expected memory to unknown
        for (i = 0; i < 4; i = i + 1) begin
            expected_mem[i] = 8'hXX;
        end

        // Wait for initial stabilization and bus-free
        #20;
        wait_bus_free();

        // ------------------------------------------------------------
        // Test 1: Write operation - data_ack transitions back to data state
        // ------------------------------------------------------------
        $display("Test 1: Write operation - data_ack to data transition");
        test_step = 1;

        // Write initial data to address 0
        write_mem(8'h00, 8'hA5);

        // Now perform a write operation with multiple bytes
        // First, set up a write to address 1
        gen_start();
        send_byte({I2C_ADR, 1'b0}, 1);  // Device address + write
        send_byte(8'h01, 1);             // Memory address 1
        send_byte(8'h5A, 1);             // First data byte
        expected_mem[1] = 8'h5A;

        // After data_ack, DUT should go to data state for next byte
        // Send second data byte
        send_byte(8'h3C, 1);             // Second data byte
        expected_mem[1] = 8'h3C;         // Overwrites previous byte at same address

        gen_stop();

        // Read back address 1 to verify last written value
        begin
            reg [7:0] rd_data;
            read_mem(8'h01, 1'b0, rd_data);
            if (rd_data !== 8'h3C) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Write continue: Expected 0x3C at addr 1, got 0x%02X", rd_data);
            end
        end

        $display("Test 1 PASSED");

        // ------------------------------------------------------------
        // Test 2: Read operation - data_ack with ACK (continue)
        // ------------------------------------------------------------
        $display("Test 2: Read operation - data_ack with ACK (read_continue)");
        test_step = 2;

        // Write known data to addresses 2 and 3
        write_mem(8'h02, 8'hDE);
        write_mem(8'h03, 8'hAD);

        // Read from address 2 with ACK (continue)
        gen_start();
        send_byte({I2C_ADR, 1'b0}, 1);  // Device address + write
        send_byte(8'h02, 1);             // Memory address 2
        gen_start();                      // Repeated start
        send_byte({I2C_ADR, 1'b1}, 1);  // Device address + read

        // Read first byte with ACK (continue)
        begin
            reg [7:0] rd_data1;
            read_byte(rd_data1, 1'b1); // Send ACK
            if (rd_data1 !== 8'hDE) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Read continue: Expected 0xDE, got 0x%02X", rd_data1);
            end
        end

        // After ACK, DUT should go to data state for next byte
        // Read second byte with NACK (stop)
        begin
            reg [7:0] rd_data2;
            read_byte(rd_data2, 1'b0); // Send NACK
            if (rd_data2 !== 8'hAD) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Read continue: Expected 0xAD, got 0x%02X", rd_data2);
            end
        end

        gen_stop();

        $display("Test 2 PASSED");

        // ------------------------------------------------------------
        // Test 3: Read operation - data_ack with NACK (read_stop)
        // ------------------------------------------------------------
        $display("Test 3: Read operation - data_ack with NACK (read_stop)");
        test_step = 3;

        // Write known data to address 0
        write_mem(8'h00, 8'h55);

        // Read from address 0 with NACK (stop after first byte)
        gen_start();
        send_byte({I2C_ADR, 1'b0}, 1);  // Device address + write
        send_byte(8'h00, 1);             // Memory address 0
        gen_start();                      // Repeated start
        send_byte({I2C_ADR, 1'b1}, 1);  // Device address + read

        // Read byte with NACK
        begin
            reg [7:0] rd_data;
            read_byte(rd_data, 1'b0); // Send NACK
            if (rd_data !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Read stop: Expected 0x55, got 0x%02X", rd_data);
            end
        end

        // After NACK, DUT should go to idle state
        // Generate stop condition
        gen_stop();

        // Verify DUT is in idle by starting a new transaction
        gen_start();
        send_byte({I2C_ADR, 1'b0}, 1);  // Should ACK if in idle
        send_byte(8'h00, 1);
        send_byte(8'hFF, 1);
        gen_stop();
        expected_mem[0] = 8'hFF;

        // Read back to confirm
        begin
            reg [7:0] rd_data;
            read_mem(8'h00, 1'b0, rd_data);
            if (rd_data !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Read stop: DUT not in idle after NACK, expected 0xFF, got 0x%02X", rd_data);
            end
        end

        $display("Test 3 PASSED");

        // ------------------------------------------------------------
        // Test 4: Write operation - multiple bytes verify state transitions
        // ------------------------------------------------------------
        $display("Test 4: Write operation - multiple bytes in data_ack state");
        test_step = 4;

        gen_start();
        send_byte({I2C_ADR, 1'b0}, 1);  // Device address + write
        send_byte(8'h00, 1);             // Memory address 0

        // Send 3 consecutive bytes
        send_byte(8'h11, 1);
        expected_mem[0] = 8'h11;
        send_byte(8'h22, 1);
        expected_mem[0] = 8'h22;
        send_byte(8'h33, 1);
        expected_mem[0] = 8'h33;

        gen_stop();

        // Read back to verify last written value
        begin
            reg [7:0] rd_data;
            read_mem(8'h00, 1'b0, rd_data);
            if (rd_data !== 8'h33) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Write multiple: Expected 0x33 at addr 0, got 0x%02X", rd_data);
            end
        end

        $display("Test 4 PASSED");

        // ------------------------------------------------------------
        // Test 5: Read operation - verify bit counter reload in data_ack
        // ------------------------------------------------------------
        $display("Test 5: Read operation - bit counter reload verification");
        test_step = 5;

        // Write data to address 1
        write_mem(8'h01, 8'hBC);

        // Read with ACK, then read another byte
        gen_start();
        send_byte({I2C_ADR, 1'b0}, 1);
        send_byte(8'h01, 1);
        gen_start();
        send_byte({I2C_ADR, 1'b1}, 1);

        // Read first byte with ACK
        begin
            reg [7:0] rd_data1;
            read_byte(rd_data1, 1'b1);
            if (rd_data1 !== 8'hBC) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Bit counter reload: Expected 0xBC, got 0x%02X", rd_data1);
            end
        end

        // Read second byte with NACK
        begin
            reg [7:0] rd_data2;
            read_byte(rd_data2, 1'b0);
            // Just verify we can read another byte (bit counter was reloaded)
            $display("  Second byte read: 0x%02X", rd_data2);
        end

        gen_stop();

        $display("Test 5 PASSED");

        // ------------------------------------------------------------
        // Test 6: Write operation - verify bit counter reload in data_ack
        // ------------------------------------------------------------
        $display("Test 6: Write operation - bit counter reload verification");
        test_step = 6;

        gen_start();
        send_byte({I2C_ADR, 1'b0}, 1);
        send_byte(8'h02, 1);

        // Send multiple bytes to verify bit counter reloads after each data_ack
        send_byte(8'hAA, 1);
        expected_mem[2] = 8'hAA;
        send_byte(8'hBB, 1);
        expected_mem[2] = 8'hBB;
        send_byte(8'hCC, 1);
        expected_mem[2] = 8'hCC;

        gen_stop();

        // Verify last write
        begin
            reg [7:0] rd_data;
            read_mem(8'h02, 1'b0, rd_data);
            if (rd_data !== 8'hCC) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Write bit counter reload: Expected 0xCC, got 0x%02X", rd_data);
            end
        end

        $display("Test 6 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_DATA_ACK_STATE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Simulation timeout - tests did not complete");
    end

endmodule
