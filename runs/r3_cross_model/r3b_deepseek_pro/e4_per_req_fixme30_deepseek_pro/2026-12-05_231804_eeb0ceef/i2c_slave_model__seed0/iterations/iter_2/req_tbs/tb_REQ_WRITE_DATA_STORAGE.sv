module tb_REQ_WRITE_DATA_STORAGE;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal testbench signals
    reg sda_drive;
    reg sda_drive_en;
    wire sda_in;
    reg sda_in_reg;

    // Assign sda as bidirectional
    assign sda = sda_drive_en ? sda_drive : 1'bz;
    assign sda_in = sda;

    // Clock generation
    localparam CLK_HALF_PERIOD = 10;

    // DUT instantiation
    i2c_slave_model #(
        .I2C_ADR(I2C_ADR)
    ) dut (
        .scl(scl),
        .sda(sda)
    );

    // Expected memory model
    reg [7:0] expected_mem [0:3];

    // Module-level arrays for multi-byte test data
    reg [7:0] multi_data [0:3];
    reg [7:0] wrap_data [0:2];

    // Task to generate start condition
    task automatic i2c_start;
        begin
            sda_drive_en = 1'b1;
            sda_drive = 1'b1;
            #(CLK_HALF_PERIOD);
            scl = 1'b1;
            #(CLK_HALF_PERIOD);
            sda_drive = 1'b0;
            #(CLK_HALF_PERIOD);
            scl = 1'b0;
            #(CLK_HALF_PERIOD);
        end
    endtask

    // Task to generate stop condition
    task automatic i2c_stop;
        begin
            sda_drive_en = 1'b1;
            sda_drive = 1'b0;
            scl = 1'b0;
            #(CLK_HALF_PERIOD);
            scl = 1'b1;
            #(CLK_HALF_PERIOD);
            sda_drive = 1'b1;
            #(CLK_HALF_PERIOD);
            scl = 1'b0;
            #(CLK_HALF_PERIOD);
            sda_drive_en = 1'b0;
        end
    endtask

    // Task to send a byte and optionally check ack
    task automatic i2c_send_byte(input [7:0] data, input bit check_ack);
        integer i;
        begin
            sda_drive_en = 1'b1;
            for (i = 7; i >= 0; i = i - 1) begin
                sda_drive = data[i];
                #(CLK_HALF_PERIOD);
                scl = 1'b1;
                #(CLK_HALF_PERIOD);
                scl = 1'b0;
                #(CLK_HALF_PERIOD);
            end
            // Release sda for ack
            sda_drive_en = 1'b0;
            #(CLK_HALF_PERIOD);
            scl = 1'b1;
            #(CLK_HALF_PERIOD);
            if (check_ack) begin
                sda_in_reg = sda_in;
                if (sda_in_reg !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Expected ACK bit low, got %b", sda_in_reg);
                end
            end
            scl = 1'b0;
            #(CLK_HALF_PERIOD);
        end
    endtask

    // Task to receive a byte and send ack
    task automatic i2c_receive_byte(output [7:0] data, input bit send_ack);
        integer i;
        begin
            sda_drive_en = 1'b0;
            data = 8'h00;
            for (i = 7; i >= 0; i = i - 1) begin
                #(CLK_HALF_PERIOD);
                scl = 1'b1;
                #(CLK_HALF_PERIOD);
                data[i] = sda_in;
                scl = 1'b0;
                #(CLK_HALF_PERIOD);
            end
            // Send ack
            sda_drive_en = 1'b1;
            sda_drive = send_ack ? 1'b0 : 1'b1;
            #(CLK_HALF_PERIOD);
            scl = 1'b1;
            #(CLK_HALF_PERIOD);
            scl = 1'b0;
            #(CLK_HALF_PERIOD);
            sda_drive_en = 1'b0;
        end
    endtask

    // Task to perform a complete write transaction
    task automatic i2c_write_byte(input [7:0] mem_addr, input [7:0] write_data);
        reg [1:0] addr_index;
        begin
            // Start condition
            i2c_start();

            // Send device address with write bit (0)
            i2c_send_byte({I2C_ADR, 1'b0}, 1'b1);

            // Send memory address
            i2c_send_byte(mem_addr, 1'b1);

            // Send data byte
            i2c_send_byte(write_data, 1'b1);

            // Stop condition
            i2c_stop();

            // Update expected memory
            addr_index = mem_addr[1:0];
            expected_mem[addr_index] = write_data;
        end
    endtask

    // Task to perform a write transaction with multiple bytes
    // Uses module-level arrays to avoid unpacked array port limitations
    task automatic i2c_write_multiple_bytes(
        input [7:0] start_mem_addr,
        input int num_bytes
    );
        int i;
        reg [1:0] addr_index;
        reg [7:0] current_byte;
        begin
            // Start condition
            i2c_start();

            // Send device address with write bit (0)
            i2c_send_byte({I2C_ADR, 1'b0}, 1'b1);

            // Send memory address
            i2c_send_byte(start_mem_addr, 1'b1);

            // Send data bytes from the global multi_data array
            for (i = 0; i < num_bytes; i = i + 1) begin
                current_byte = multi_data[i];
                i2c_send_byte(current_byte, 1'b1);
                // Update expected memory (address auto-increments)
                addr_index = (start_mem_addr + i) & 2'b11;
                expected_mem[addr_index] = current_byte;
            end

            // Stop condition
            i2c_stop();
        end
    endtask

    // Task to perform a write transaction with wrap-around data
    // Uses module-level wrap_data array
    task automatic i2c_write_wrap_bytes(
        input [7:0] start_mem_addr,
        input int num_bytes
    );
        int i;
        reg [1:0] addr_index;
        reg [7:0] current_byte;
        begin
            // Start condition
            i2c_start();

            // Send device address with write bit (0)
            i2c_send_byte({I2C_ADR, 1'b0}, 1'b1);

            // Send memory address
            i2c_send_byte(start_mem_addr, 1'b1);

            // Send data bytes from the global wrap_data array
            for (i = 0; i < num_bytes; i = i + 1) begin
                current_byte = wrap_data[i];
                i2c_send_byte(current_byte, 1'b1);
                // Update expected memory (address auto-increments with wrap)
                addr_index = (start_mem_addr + i) & 2'b11;
                expected_mem[addr_index] = current_byte;
            end

            // Stop condition
            i2c_stop();
        end
    endtask

    // Task to read a byte from DUT memory via I2C
    task automatic i2c_read_byte(input [7:0] mem_addr, output [7:0] read_data);
        begin
            // Start condition
            i2c_start();

            // Send device address with write bit (0) for memory address
            i2c_send_byte({I2C_ADR, 1'b0}, 1'b1);

            // Send memory address
            i2c_send_byte(mem_addr, 1'b1);

            // Repeated start
            i2c_start();

            // Send device address with read bit (1)
            i2c_send_byte({I2C_ADR, 1'b1}, 1'b1);

            // Receive data byte with NACK
            i2c_receive_byte(read_data, 1'b1);

            // Stop condition
            i2c_stop();
        end
    endtask

    // Task to verify DUT memory content
    task automatic verify_memory(input [7:0] addr, input [7:0] expected_data);
        reg [7:0] read_data;
        begin
            i2c_read_byte(addr, read_data);
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Memory mismatch at addr %0d. Expected: 0x%0h, Got: 0x%0h",
                       addr, expected_data, read_data);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        scl = 1'b0;
        sda_drive_en = 1'b0;
        sda_drive = 1'b1;
        sda_in_reg = 1'b1;

        // Initialize expected memory to unknown
        expected_mem[0] = 8'hXX;
        expected_mem[1] = 8'hXX;
        expected_mem[2] = 8'hXX;
        expected_mem[3] = 8'hXX;

        // Wait for DUT to settle
        #100;

        // Test 1: Single byte write to address 0
        $display("Test 1: Single byte write to address 0");
        i2c_write_byte(8'h00, 8'hA5);
        verify_memory(8'h00, 8'hA5);

        // Test 2: Single byte write to address 1
        $display("Test 2: Single byte write to address 1");
        i2c_write_byte(8'h01, 8'h5A);
        verify_memory(8'h01, 8'h5A);

        // Test 3: Single byte write to address 2
        $display("Test 3: Single byte write to address 2");
        i2c_write_byte(8'h02, 8'h3C);
        verify_memory(8'h02, 8'h3C);

        // Test 4: Single byte write to address 3
        $display("Test 4: Single byte write to address 3");
        i2c_write_byte(8'h03, 8'hC3);
        verify_memory(8'h03, 8'hC3);

        // Test 5: Write to address 0 again (overwrite)
        $display("Test 5: Overwrite address 0");
        i2c_write_byte(8'h00, 8'hFF);
        verify_memory(8'h00, 8'hFF);

        // Test 6: Multiple byte write starting at address 0
        $display("Test 6: Multiple byte write starting at address 0");
        multi_data[0] = 8'h11;
        multi_data[1] = 8'h22;
        multi_data[2] = 8'h33;
        multi_data[3] = 8'h44;
        i2c_write_multiple_bytes(8'h00, 4);
        verify_memory(8'h00, 8'h11);
        verify_memory(8'h01, 8'h22);
        verify_memory(8'h02, 8'h33);
        verify_memory(8'h03, 8'h44);

        // Test 7: Multiple byte write with address wrap-around
        $display("Test 7: Multiple byte write with address wrap-around");
        wrap_data[0] = 8'hAA;
        wrap_data[1] = 8'hBB;
        wrap_data[2] = 8'hCC;
        i2c_write_wrap_bytes(8'h02, 3);
        verify_memory(8'h02, 8'hAA);
        verify_memory(8'h03, 8'hBB);
        verify_memory(8'h00, 8'hCC); // Wraps to 0

        // Test 8: Write data in progress - verify intermediate state
        // We'll start a write transaction but stop before completion
        // to ensure partial writes don't corrupt memory
        $display("Test 8: Write data in progress - partial transaction");
        begin
            reg [7:0] pre_read;
            // Read current value at addr 0
            i2c_read_byte(8'h00, pre_read);

            // Start a write but don't complete it
            i2c_start();
            i2c_send_byte({I2C_ADR, 1'b0}, 1'b1);
            i2c_send_byte(8'h00, 1'b1);
            // Send only 4 bits of data then stop
            sda_drive_en = 1'b1;
            sda_drive = 1'b1; // bit 7
            #(CLK_HALF_PERIOD);
            scl = 1'b1;
            #(CLK_HALF_PERIOD);
            scl = 1'b0;
            #(CLK_HALF_PERIOD);
            sda_drive = 1'b0; // bit 6
            #(CLK_HALF_PERIOD);
            scl = 1'b1;
            #(CLK_HALF_PERIOD);
            scl = 1'b0;
            #(CLK_HALF_PERIOD);
            sda_drive = 1'b1; // bit 5
            #(CLK_HALF_PERIOD);
            scl = 1'b1;
            #(CLK_HALF_PERIOD);
            scl = 1'b0;
            #(CLK_HALF_PERIOD);
            sda_drive = 1'b0; // bit 4
            #(CLK_HALF_PERIOD);
            scl = 1'b1;
            #(CLK_HALF_PERIOD);
            scl = 1'b0;
            #(CLK_HALF_PERIOD);
            // Abort with stop condition
            i2c_stop();

            // Verify memory at addr 0 is unchanged
            verify_memory(8'h00, pre_read);
        end

        // Test 9: Write to non-existent address (beyond 4-byte memory)
        // Address bits beyond [1:0] should be ignored, so addr 4 maps to 0
        $display("Test 9: Write to address 4 (should wrap to 0)");
        i2c_write_byte(8'h04, 8'hDE);
        verify_memory(8'h00, 8'hDE);

        // Test 10: Write to address 5 (should wrap to 1)
        $display("Test 10: Write to address 5 (should wrap to 1)");
        i2c_write_byte(8'h05, 8'hAD);
        verify_memory(8'h01, 8'hAD);

        // Test 11: Write to address 6 (should wrap to 2)
        $display("Test 11: Write to address 6 (should wrap to 2)");
        i2c_write_byte(8'h06, 8'hBE);
        verify_memory(8'h02, 8'hBE);

        // Test 12: Write to address 7 (should wrap to 3)
        $display("Test 12: Write to address 7 (should wrap to 3)");
        i2c_write_byte(8'h07, 8'hEF);
        verify_memory(8'h03, 8'hEF);

        // Test 13: Write all zeros
        $display("Test 13: Write all zeros to address 0");
        i2c_write_byte(8'h00, 8'h00);
        verify_memory(8'h00, 8'h00);

        // Test 14: Write all ones
        $display("Test 14: Write all ones to address 1");
        i2c_write_byte(8'h01, 8'hFF);
        verify_memory(8'h01, 8'hFF);

        // Test 15: Sequential writes to same address
        $display("Test 15: Sequential writes to same address");
        i2c_write_byte(8'h02, 8'h10);
        verify_memory(8'h02, 8'h10);
        i2c_write_byte(8'h02, 8'h20);
        verify_memory(8'h02, 8'h20);
        i2c_write_byte(8'h02, 8'h30);
        verify_memory(8'h02, 8'h30);

        // All tests passed
        $display("PASS: [REQ_WRITE_DATA_STORAGE]");
        $finish;
    end

endmodule
