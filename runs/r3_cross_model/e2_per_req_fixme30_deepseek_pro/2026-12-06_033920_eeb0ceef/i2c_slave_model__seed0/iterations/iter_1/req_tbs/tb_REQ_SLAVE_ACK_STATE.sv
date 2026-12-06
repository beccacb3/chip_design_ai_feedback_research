module tb_REQ_SLAVE_ACK_STATE;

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
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for address write");
        end

        // After ACK, DUT should be in get_mem_adr state for write operation.
        // Send memory address 0x00
        i2c_write_byte(8'h00, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for memory address");
        end

        // Send data byte 0xAA to memory address 0x00
        i2c_write_byte(8'hAA, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for data byte");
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
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for address write (read setup)");
        end

        // Send memory address 0x00
        i2c_write_byte(8'h00, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for memory address (read setup)");
        end

        // Repeated start for read
        i2c_start();

        // Send slave address with read bit (R/W=1)
        i2c_write_byte({I2C_ADR, 1'b1}, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for address read");
        end

        // Read data byte
        i2c_read_byte(read_data, 1'b1); // NACK after read
        if (read_data !== expected_mem[0]) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read data mismatch. Expected: %h, Got: %h", expected_mem[0], read_data);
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
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for address write (test2 setup)");
        end
        i2c_write_byte(8'h01, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for memory address (test2 setup)");
        end
        i2c_write_byte(8'h5A, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for data byte (test2 setup)");
        end
        expected_mem[1] = 8'h5A;
        i2c_stop();
        #(CLK_PERIOD * 2);

        // Now perform read operation
        i2c_start();
        // Send slave address with write bit to set memory address
        i2c_write_byte({I2C_ADR, 1'b0}, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for address write (test2 read setup)");
        end
        i2c_write_byte(8'h01, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for memory address (test2 read setup)");
        end

        // Repeated start for read
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave for address read (test2)");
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
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] MSB not driven correctly after read ACK. Expected: %b, Got: %b", expected_mem[1][7], sda);
        end

        // Complete the read of the full byte
        i2c_read_byte(read_data, 1'b1); // NACK
        if (read_data !== expected_mem[1]) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read data mismatch in test2. Expected: %h, Got: %h", expected_mem[1], read_data);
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
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK from slave (test3 setup)");
        end
        i2c_write_byte(8'h02, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for mem addr (test3 setup)");
        end
        i2c_write_byte(8'h3C, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for data (test3 setup)");
        end
        expected_mem[2] = 8'h3C;
        i2c_stop();
        #(CLK_PERIOD * 2);

        // Read back to verify
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK (test3 read setup)");
        end
        i2c_write_byte(8'h02, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for mem addr (test3 read setup)");
        end
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for read (test3)");
        end
        i2c_read_byte(read_data, 1'b1);
        if (read_data !== expected_mem[2]) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read data mismatch in test3. Expected: %h, Got: %h", expected_mem[2], read_data);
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
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK (test4 setup)");
        end
        i2c_write_byte(8'h00, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for mem addr (test4 setup)");
        end
        i2c_write_byte(8'h11, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for data0 (test4 setup)");
        end
        expected_mem[0] = 8'h11;
        i2c_write_byte(8'h22, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for data1 (test4 setup)");
        end
        expected_mem[1] = 8'h22;
        i2c_stop();
        #(CLK_PERIOD * 2);

        // Read multiple bytes starting from address 0x00
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK (test4 read setup)");
        end
        i2c_write_byte(8'h00, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for mem addr (test4 read setup)");
        end
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for read (test4)");
        end

        // Read first byte with ACK
        i2c_read_byte(read_data, 1'b0); // ACK
        if (read_data !== expected_mem[0]) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read data0 mismatch in test4. Expected: %h, Got: %h", expected_mem[0], read_data);
        end

        // Read second byte with NACK
        i2c_read_byte(read_data, 1'b1); // NACK
        if (read_data !== expected_mem[1]) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read data1 mismatch in test4. Expected: %h, Got: %h", expected_mem[1], read_data);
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
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK (test5 setup)");
        end
        i2c_write_byte(8'h03, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for mem addr (test5 setup)");
        end
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for read (test5)");
        end
        i2c_read_byte(read_data, 1'b1); // NACK
        i2c_stop();
        #(CLK_PERIOD * 2);

        // Now do a write operation
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for write after read (test5)");
        end
        // After ACK, should be in get_mem_adr state
        i2c_write_byte(8'h03, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for mem addr after read (test5)");
        end
        i2c_write_byte(8'h77, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for data after read (test5)");
        end
        expected_mem[3] = 8'h77;
        i2c_stop();
        #(CLK_PERIOD * 2);

        // Verify the write
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK (test5 verify)");
        end
        i2c_write_byte(8'h03, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for mem addr (test5 verify)");
        end
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, ack_bit);
        if (ack_bit !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] No ACK for read (test5 verify)");
        end
        i2c_read_byte(read_data, 1'b1);
        if (read_data !== expected_mem[3]) begin
            $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read data mismatch in test5. Expected: %h, Got: %h", expected_mem[3], read_data);
        end
        i2c_stop();
        #(CLK_PERIOD * 2);

        $display("TEST 5 PASSED: Write after read (direction change)");

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_SLAVE_ACK_STATE]");
        $finish;
    end

endmodule
