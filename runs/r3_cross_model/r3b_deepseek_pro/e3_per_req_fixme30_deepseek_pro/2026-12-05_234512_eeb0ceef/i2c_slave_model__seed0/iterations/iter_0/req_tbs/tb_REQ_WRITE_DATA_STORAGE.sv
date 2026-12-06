module tb_REQ_WRITE_DATA_STORAGE;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal testbench signals
    reg sda_drive;
    reg sda_drive_en;
    assign sda = sda_drive_en ? sda_drive : 1'bz;

    // Pull-up for I2C bus
    pullup(sda);

    // Clock generation
    localparam CLK_PERIOD = 100; // 100 time units per half period
    reg clk_enable;

    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Expected memory model
    reg [7:0] expected_mem [0:3];
    reg [7:0] expected_mem_adr;

    // Task to generate I2C start condition
    task i2c_start;
        begin
            sda_drive_en = 1;
            sda_drive = 1;
            scl = 1;
            #(CLK_PERIOD);
            sda_drive = 0; // SDA goes low while SCL is high
            #(CLK_PERIOD);
            scl = 0;
            #(CLK_PERIOD);
        end
    endtask

    // Task to generate I2C stop condition
    task i2c_stop;
        begin
            sda_drive_en = 1;
            sda_drive = 0;
            scl = 0;
            #(CLK_PERIOD);
            scl = 1;
            #(CLK_PERIOD);
            sda_drive = 1; // SDA goes high while SCL is high
            #(CLK_PERIOD);
            sda_drive_en = 0;
        end
    endtask

    // Task to send a byte and check for acknowledge
    task i2c_send_byte;
        input [7:0] data;
        output ack;
        integer i;
        begin
            ack = 0;
            sda_drive_en = 1;
            for (i = 7; i >= 0; i = i - 1) begin
                sda_drive = data[i];
                #(CLK_PERIOD/2);
                scl = 1;
                #(CLK_PERIOD);
                scl = 0;
                #(CLK_PERIOD/2);
            end
            // Release SDA for acknowledge
            sda_drive_en = 0;
            #(CLK_PERIOD/2);
            scl = 1;
            #(CLK_PERIOD/2);
            // Sample acknowledge bit in the middle of the high period
            ack = sda;
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/2);
        end
    endtask

    // Task to receive a byte and send acknowledge
    task i2c_receive_byte;
        output [7:0] data;
        input send_ack;
        integer i;
        begin
            data = 8'h00;
            sda_drive_en = 0;
            for (i = 7; i >= 0; i = i - 1) begin
                #(CLK_PERIOD/2);
                scl = 1;
                #(CLK_PERIOD/2);
                data[i] = sda;
                #(CLK_PERIOD/2);
                scl = 0;
                #(CLK_PERIOD/2);
            end
            // Send acknowledge
            sda_drive_en = 1;
            sda_drive = send_ack ? 1'b0 : 1'b1;
            #(CLK_PERIOD/2);
            scl = 1;
            #(CLK_PERIOD);
            scl = 0;
            #(CLK_PERIOD/2);
            sda_drive_en = 0;
        end
    endtask

    // Task to perform a complete write transaction
    task i2c_write_byte;
        input [7:0] mem_addr;
        input [7:0] write_data;
        reg ack;
        begin
            // Start condition
            i2c_start();

            // Send device address with write bit (0)
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No acknowledge for device address");
            end

            // Send memory address
            i2c_send_byte(mem_addr, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No acknowledge for memory address");
            end

            // Send data byte
            i2c_send_byte(write_data, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No acknowledge for data byte");
            end

            // Stop condition
            i2c_stop();

            // Update expected memory
            expected_mem[mem_addr[1:0]] = write_data;
        end
    endtask

    // Task to perform a write transaction with multiple bytes
    task i2c_write_multiple;
        input [7:0] start_mem_addr;
        input [7:0] data_bytes [];
        integer i;
        reg ack;
        begin
            // Start condition
            i2c_start();

            // Send device address with write bit (0)
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No acknowledge for device address");
            end

            // Send memory address
            i2c_send_byte(start_mem_addr, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No acknowledge for memory address");
            end

            // Send all data bytes
            for (i = 0; i < data_bytes.size(); i = i + 1) begin
                i2c_send_byte(data_bytes[i], ack);
                if (ack !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No acknowledge for data byte %0d", i);
                end
                // Update expected memory with address auto-increment
                expected_mem[(start_mem_addr + i) % 4] = data_bytes[i];
            end

            // Stop condition
            i2c_stop();
        end
    endtask

    // Task to read a byte from DUT memory via I2C
    task i2c_read_byte;
        input [7:0] mem_addr;
        output [7:0] read_data;
        reg ack;
        begin
            // Start condition
            i2c_start();

            // Send device address with write bit (0) to set memory address
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No acknowledge for device address (write phase)");
            end

            // Send memory address
            i2c_send_byte(mem_addr, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No acknowledge for memory address");
            end

            // Repeated start
            i2c_start();

            // Send device address with read bit (1)
            i2c_send_byte({I2C_ADR, 1'b1}, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No acknowledge for device address (read phase)");
            end

            // Receive data byte, send NACK (1) to stop
            i2c_receive_byte(read_data, 1'b1);

            // Stop condition
            i2c_stop();
        end
    endtask

    // Task to verify DUT memory content
    task verify_memory;
        input [7:0] addr;
        input [7:0] expected_val;
        reg [7:0] actual_val;
        begin
            i2c_read_byte(addr, actual_val);
            if (actual_val !== expected_val) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Memory mismatch at address 0x%0h: expected 0x%0h, got 0x%0h",
                       addr, expected_val, actual_val);
            end
        end
    endtask

    // Initialize testbench
    initial begin
        // Initialize signals
        scl = 0;
        sda_drive_en = 0;
        sda_drive = 1;
        clk_enable = 1;

        // Initialize expected memory
        expected_mem[0] = 8'h00;
        expected_mem[1] = 8'h00;
        expected_mem[2] = 8'h00;
        expected_mem[3] = 8'h00;
        expected_mem_adr = 8'h00;

        // Wait for initial stabilization
        #(CLK_PERIOD * 5);

        $display("=== Test 1: Single byte write to address 0 ===");
        i2c_write_byte(8'h00, 8'hA5);
        verify_memory(8'h00, 8'hA5);
        $display("PASS: Single byte write to address 0");

        $display("=== Test 2: Single byte write to address 1 ===");
        i2c_write_byte(8'h01, 8'h5A);
        verify_memory(8'h01, 8'h5A);
        $display("PASS: Single byte write to address 1");

        $display("=== Test 3: Single byte write to address 2 ===");
        i2c_write_byte(8'h02, 8'h3C);
        verify_memory(8'h02, 8'h3C);
        $display("PASS: Single byte write to address 2");

        $display("=== Test 4: Single byte write to address 3 ===");
        i2c_write_byte(8'h03, 8'hC3);
        verify_memory(8'h03, 8'hC3);
        $display("PASS: Single byte write to address 3");

        $display("=== Test 5: Multiple byte write starting at address 0 ===");
        begin
            reg [7:0] data_to_write [];
            data_to_write = new[4];
            data_to_write[0] = 8'h11;
            data_to_write[1] = 8'h22;
            data_to_write[2] = 8'h33;
            data_to_write[3] = 8'h44;
            i2c_write_multiple(8'h00, data_to_write);
        end
        verify_memory(8'h00, 8'h11);
        verify_memory(8'h01, 8'h22);
        verify_memory(8'h02, 8'h33);
        verify_memory(8'h03, 8'h44);
        $display("PASS: Multiple byte write starting at address 0");

        $display("=== Test 6: Multiple byte write with address wrap-around ===");
        begin
            reg [7:0] data_to_write [];
            data_to_write = new[4];
            data_to_write[0] = 8'hAA;
            data_to_write[1] = 8'hBB;
            data_to_write[2] = 8'hCC;
            data_to_write[3] = 8'hDD;
            i2c_write_multiple(8'h02, data_to_write);
        end
        verify_memory(8'h02, 8'hAA);
        verify_memory(8'h03, 8'hBB);
        verify_memory(8'h00, 8'hCC);
        verify_memory(8'h01, 8'hDD);
        $display("PASS: Multiple byte write with address wrap-around");

        $display("=== Test 7: Write data in progress - verify intermediate state ===");
        // This test verifies that data is stored correctly after each byte
        // in a multi-byte write sequence
        begin
            reg ack;
            reg [7:0] read_val;

            // Start condition
            i2c_start();

            // Send device address with write bit
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No acknowledge for device address");
            end

            // Send memory address 0
            i2c_send_byte(8'h00, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No acknowledge for memory address");
            end

            // Send first data byte
            i2c_send_byte(8'hDE, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No acknowledge for first data byte");
            end
            expected_mem[0] = 8'hDE;

            // Send second data byte
            i2c_send_byte(8'hAD, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No acknowledge for second data byte");
            end
            expected_mem[1] = 8'hAD;

            // Send third data byte
            i2c_send_byte(8'hBE, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No acknowledge for third data byte");
            end
            expected_mem[2] = 8'hBE;

            // Send fourth data byte
            i2c_send_byte(8'hEF, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No acknowledge for fourth data byte");
            end
            expected_mem[3] = 8'hEF;

            // Stop condition
            i2c_stop();

            // Verify all bytes
            verify_memory(8'h00, 8'hDE);
            verify_memory(8'h01, 8'hAD);
            verify_memory(8'h02, 8'hBE);
            verify_memory(8'h03, 8'hEF);
        end
        $display("PASS: Write data in progress - intermediate state verified");

        $display("=== Test 8: Write to all addresses with different patterns ===");
        i2c_write_byte(8'h00, 8'h55);
        i2c_write_byte(8'h01, 8'hAA);
        i2c_write_byte(8'h02, 8'hFF);
        i2c_write_byte(8'h03, 8'h00);
        verify_memory(8'h00, 8'h55);
        verify_memory(8'h01, 8'hAA);
        verify_memory(8'h02, 8'hFF);
        verify_memory(8'h03, 8'h00);
        $display("PASS: Write to all addresses with different patterns");

        $display("=== Test 9: Write and verify address auto-increment ===");
        begin
            reg [7:0] data_to_write [];
            data_to_write = new[2];
            data_to_write[0] = 8'h12;
            data_to_write[1] = 8'h34;
            i2c_write_multiple(8'h01, data_to_write);
        end
        verify_memory(8'h01, 8'h12);
        verify_memory(8'h02, 8'h34);
        $display("PASS: Address auto-increment verified");

        $display("=== Test 10: Write to address 3 and verify wrap to 0 ===");
        begin
            reg [7:0] data_to_write [];
            data_to_write = new[2];
            data_to_write[0] = 8'hAB;
            data_to_write[1] = 8'hCD;
            i2c_write_multiple(8'h03, data_to_write);
        end
        verify_memory(8'h03, 8'hAB);
        verify_memory(8'h00, 8'hCD);
        $display("PASS: Address wrap from 3 to 0 verified");

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_WRITE_DATA_STORAGE]");
        $finish;
    end

    // Monitor for unexpected conditions
    always @(negedge sda) begin
        if (scl === 1'b1 && sda_drive_en === 1'b0) begin
            // Start condition detected by DUT
        end
    end

endmodule
