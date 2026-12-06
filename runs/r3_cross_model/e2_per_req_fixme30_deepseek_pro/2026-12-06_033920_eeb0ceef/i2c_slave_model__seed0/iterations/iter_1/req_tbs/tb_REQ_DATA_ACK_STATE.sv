module tb_REQ_DATA_ACK_STATE;
    // DUT interface
    reg scl;
    wire sda;
    
    // Testbench control
    reg tb_sda_out;
    reg tb_sda_oe;
    assign sda = tb_sda_oe ? tb_sda_out : 1'bz;
    
    // Pull-up for I2C
    pullup(sda);
    
    // DUT instance
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Clock generation
    localparam CLK_PERIOD = 100;
    
    // Test variables
    integer test_num;
    reg [7:0] expected_mem [0:3];
    reg [7:0] read_data;
    
    // Global array for multi-byte read results (fixed size)
    reg [7:0] read_vals_arr [0:3];
    
    // Task to generate start condition
    task automatic gen_start;
        tb_sda_oe = 1;
        tb_sda_out = 1;
        scl = 1;
        #(CLK_PERIOD/2);
        tb_sda_out = 0;
        #(CLK_PERIOD/2);
        scl = 0;
        #(CLK_PERIOD/2);
    endtask
    
    // Task to generate stop condition
    task automatic gen_stop;
        tb_sda_oe = 1;
        tb_sda_out = 0;
        scl = 0;
        #(CLK_PERIOD/2);
        scl = 1;
        #(CLK_PERIOD/2);
        tb_sda_out = 1;
        #(CLK_PERIOD/2);
        tb_sda_oe = 0;
    endtask
    
    // Task to send a byte and check ack
    task automatic send_byte(input [7:0] data, output reg ack_received);
        integer i;
        tb_sda_oe = 1;
        for (i = 7; i >= 0; i = i - 1) begin
            tb_sda_out = data[i];
            #(CLK_PERIOD/4);
            scl = 1;
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/4);
        end
        // Release SDA for ack
        tb_sda_oe = 0;
        #(CLK_PERIOD/4);
        scl = 1;
        #(CLK_PERIOD/4);
        ack_received = (sda === 1'b0);
        #(CLK_PERIOD/4);
        scl = 0;
        #(CLK_PERIOD/4);
    endtask
    
    // Task to receive a byte and send ack/nack
    task automatic receive_byte(input bit send_ack, output reg [7:0] data);
        integer i;
        tb_sda_oe = 0;
        for (i = 7; i >= 0; i = i - 1) begin
            #(CLK_PERIOD/4);
            scl = 1;
            #(CLK_PERIOD/4);
            data[i] = sda;
            #(CLK_PERIOD/4);
            scl = 0;
            #(CLK_PERIOD/4);
        end
        // Send ack or nack
        tb_sda_oe = 1;
        tb_sda_out = send_ack ? 1'b0 : 1'b1;
        #(CLK_PERIOD/4);
        scl = 1;
        #(CLK_PERIOD/2);
        scl = 0;
        #(CLK_PERIOD/4);
        tb_sda_oe = 0;
    endtask
    
    // Task to perform a complete write transaction
    task automatic do_write(input [7:0] mem_addr, input [7:0] write_data);
        reg ack;
        // Start
        gen_start();
        // Send slave address + write
        send_byte({7'b001_0000, 1'b0}, ack);
        if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ack on slave address write");
        // Send memory address
        send_byte(mem_addr, ack);
        if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ack on memory address");
        // Send data
        send_byte(write_data, ack);
        if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ack on data byte");
        // Stop
        gen_stop();
        // Update expected memory
        expected_mem[mem_addr[1:0]] = write_data;
    endtask
    
    // Task to perform a read transaction (single byte)
    task automatic do_read(input [7:0] mem_addr, output reg [7:0] read_val);
        reg ack;
        // Start
        gen_start();
        // Send slave address + write
        send_byte({7'b001_0000, 1'b0}, ack);
        if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ack on slave address write for read");
        // Send memory address
        send_byte(mem_addr, ack);
        if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ack on memory address for read");
        // Repeated start
        gen_start();
        // Send slave address + read
        send_byte({7'b001_0000, 1'b1}, ack);
        if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ack on slave address read");
        // Receive data byte with NACK (to stop)
        receive_byte(1'b0, read_val);
        // Stop
        gen_stop();
    endtask
    
    // Task to perform a read transaction with multiple bytes
    // Results stored in global read_vals_arr[0..num_bytes-1]
    task automatic do_read_multi(input [7:0] mem_addr, input int num_bytes);
        reg ack;
        int i;
        reg [7:0] temp_data;
        // Start
        gen_start();
        // Send slave address + write
        send_byte({7'b001_0000, 1'b0}, ack);
        if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ack on slave address write for multi-read");
        // Send memory address
        send_byte(mem_addr, ack);
        if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ack on memory address for multi-read");
        // Repeated start
        gen_start();
        // Send slave address + read
        send_byte({7'b001_0000, 1'b1}, ack);
        if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ack on slave address read for multi-read");
        // Receive data bytes
        for (i = 0; i < num_bytes; i = i + 1) begin
            if (i == num_bytes - 1)
                receive_byte(1'b0, temp_data); // NACK on last byte
            else
                receive_byte(1'b1, temp_data); // ACK on intermediate bytes
            read_vals_arr[i] = temp_data;
        end
        // Stop
        gen_stop();
    endtask
    
    // Task to initialize DUT to a known state
    task automatic init_dut;
        integer i;
        reg ack;
        // Write known values to all memory locations
        for (i = 0; i < 4; i = i + 1) begin
            do_write(i[7:0], 8'hA0 + i[7:0]);
        end
    endtask
    
    // Task to check DUT memory
    task automatic check_mem(input [7:0] addr, input [7:0] expected);
        reg [7:0] actual;
        do_read(addr, actual);
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Memory mismatch at addr %0h: expected %0h, got %0h",
                   addr, expected, actual);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        scl = 0;
        tb_sda_oe = 0;
        tb_sda_out = 1;
        test_num = 0;
        
        // Initialize expected memory
        expected_mem[0] = 8'h00;
        expected_mem[1] = 8'h00;
        expected_mem[2] = 8'h00;
        expected_mem[3] = 8'h00;
        
        // Initialize read_vals_arr
        read_vals_arr[0] = 8'h00;
        read_vals_arr[1] = 8'h00;
        read_vals_arr[2] = 8'h00;
        read_vals_arr[3] = 8'h00;
        
        // Wait for initial stabilization
        #(CLK_PERIOD * 2);
        
        // Initialize DUT with known values
        init_dut();
        
        // ============================================
        // TEST 1: write_continue scenario
        // After a write data byte, DUT should transition from data_ack back to data state
        // to receive another data byte
        // ============================================
        $display("TEST 1: write_continue - multiple write bytes");
        test_num = 1;
        begin
            reg ack;
            // Start
            gen_start();
            // Send slave address + write
            send_byte({7'b001_0000, 1'b0}, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test1: No ack on slave address");
            // Send memory address 0
            send_byte(8'h00, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test1: No ack on memory address");
            // Send first data byte
            send_byte(8'h55, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test1: No ack on first data byte");
            // Send second data byte (this tests write_continue: data_ack -> data)
            send_byte(8'hAA, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test1: No ack on second data byte");
            // Send third data byte
            send_byte(8'h33, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test1: No ack on third data byte");
            // Stop
            gen_stop();
            // Update expected memory (address auto-increments)
            expected_mem[0] = 8'h55;
            expected_mem[1] = 8'hAA;
            expected_mem[2] = 8'h33;
            // Verify memory
            check_mem(8'h00, 8'h55);
            check_mem(8'h01, 8'hAA);
            check_mem(8'h02, 8'h33);
        end
        $display("TEST 1 PASSED");
        
        // ============================================
        // TEST 2: read_continue scenario
        // After a read data byte with ACK from master, DUT should transition
        // from data_ack back to data state to send another byte
        // ============================================
        $display("TEST 2: read_continue - multiple read bytes with ACK");
        test_num = 2;
        begin
            // Write known values first
            do_write(8'h00, 8'h11);
            do_write(8'h01, 8'h22);
            do_write(8'h02, 8'h33);
            // Read multiple bytes
            do_read_multi(8'h00, 3);
            // Check read values from global array
            if (read_vals_arr[0] !== 8'h11)
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test2: First read byte mismatch: expected %0h, got %0h", 8'h11, read_vals_arr[0]);
            if (read_vals_arr[1] !== 8'h22)
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test2: Second read byte mismatch: expected %0h, got %0h", 8'h22, read_vals_arr[1]);
            if (read_vals_arr[2] !== 8'h33)
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test2: Third read byte mismatch: expected %0h, got %0h", 8'h33, read_vals_arr[2]);
        end
        $display("TEST 2 PASSED");
        
        // ============================================
        // TEST 3: read_stop scenario
        // After a read data byte with NACK from master, DUT should transition
        // from data_ack to idle state
        // ============================================
        $display("TEST 3: read_stop - single read byte with NACK");
        test_num = 3;
        begin
            reg [7:0] read_val;
            // Write a known value
            do_write(8'h03, 8'hCC);
            // Read single byte (NACK after read)
            do_read(8'h03, read_val);
            // Check read value
            if (read_val !== 8'hCC)
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test3: Read byte mismatch: expected %0h, got %0h", 8'hCC, read_val);
            // After NACK and stop, DUT should be in idle and ready for new transaction
            // Verify by doing another write
            do_write(8'h03, 8'hDD);
            check_mem(8'h03, 8'hDD);
        end
        $display("TEST 3 PASSED");
        
        // ============================================
        // TEST 4: read_continue then read_stop
        // Verify that after multiple ACKs (continue) and then a NACK (stop),
        // the DUT properly transitions to idle
        // ============================================
        $display("TEST 4: read_continue followed by read_stop");
        test_num = 4;
        begin
            // Write known values
            do_write(8'h00, 8'hDE);
            do_write(8'h01, 8'hAD);
            // Read two bytes: first with ACK (continue), second with NACK (stop)
            do_read_multi(8'h00, 2);
            // Check read values from global array
            if (read_vals_arr[0] !== 8'hDE)
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test4: First read byte mismatch: expected %0h, got %0h", 8'hDE, read_vals_arr[0]);
            if (read_vals_arr[1] !== 8'hAD)
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test4: Second read byte mismatch: expected %0h, got %0h", 8'hAD, read_vals_arr[1]);
            // Verify DUT is back in idle by doing a new write
            do_write(8'h02, 8'hBE);
            check_mem(8'h02, 8'hBE);
        end
        $display("TEST 4 PASSED");
        
        // ============================================
        // TEST 5: write_continue with address wrap-around
        // Verify that after data_ack, DUT goes to data state and handles
        // memory address auto-increment correctly
        // ============================================
        $display("TEST 5: write_continue with address auto-increment");
        test_num = 5;
        begin
            reg ack;
            // Start
            gen_start();
            // Send slave address + write
            send_byte({7'b001_0000, 1'b0}, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test5: No ack on slave address");
            // Send memory address 2
            send_byte(8'h02, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test5: No ack on memory address");
            // Send data to addr 2
            send_byte(8'h01, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test5: No ack on data byte 1");
            // Send data to addr 3 (auto-increment)
            send_byte(8'h02, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test5: No ack on data byte 2");
            // Send data to addr 0 (wrap)
            send_byte(8'h03, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test5: No ack on data byte 3");
            // Stop
            gen_stop();
            // Update expected memory
            expected_mem[2] = 8'h01;
            expected_mem[3] = 8'h02;
            expected_mem[0] = 8'h03;
            // Verify
            check_mem(8'h02, 8'h01);
            check_mem(8'h03, 8'h02);
            check_mem(8'h00, 8'h03);
        end
        $display("TEST 5 PASSED");
        
        // ============================================
        // TEST 6: read_continue with address wrap-around
        // Verify read continues properly with auto-increment
        // ============================================
        $display("TEST 6: read_continue with address auto-increment");
        test_num = 6;
        begin
            // Write known values
            do_write(8'h02, 8'hAA);
            do_write(8'h03, 8'hBB);
            do_write(8'h00, 8'hCC);
            do_write(8'h01, 8'hDD);
            // Read 4 bytes starting from addr 2
            do_read_multi(8'h02, 4);
            // Check read values from global array
            if (read_vals_arr[0] !== 8'hAA)
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test6: Read byte 0 mismatch: expected %0h, got %0h", 8'hAA, read_vals_arr[0]);
            if (read_vals_arr[1] !== 8'hBB)
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test6: Read byte 1 mismatch: expected %0h, got %0h", 8'hBB, read_vals_arr[1]);
            if (read_vals_arr[2] !== 8'hCC)
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test6: Read byte 2 mismatch: expected %0h, got %0h", 8'hCC, read_vals_arr[2]);
            if (read_vals_arr[3] !== 8'hDD)
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test6: Read byte 3 mismatch: expected %0h, got %0h", 8'hDD, read_vals_arr[3]);
        end
        $display("TEST 6 PASSED");
        
        // ============================================
        // TEST 7: Verify bit counter reload in data_ack state
        // After data_ack, bit_cnt should be reloaded for next byte
        // This is implicitly tested by successful multi-byte transfers above,
        // but we add an explicit check by verifying that after a write_continue,
        // the DUT can correctly receive another full byte
        // ============================================
        $display("TEST 7: Bit counter reload verification");
        test_num = 7;
        begin
            reg ack;
            // Start
            gen_start();
            // Send slave address + write
            send_byte({7'b001_0000, 1'b0}, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test7: No ack on slave address");
            // Send memory address 0
            send_byte(8'h00, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test7: No ack on memory address");
            // Send 10 consecutive data bytes to stress bit counter reload
            send_byte(8'h10, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test7: No ack on data byte 1");
            send_byte(8'h20, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test7: No ack on data byte 2");
            send_byte(8'h30, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test7: No ack on data byte 3");
            send_byte(8'h40, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test7: No ack on data byte 4");
            send_byte(8'h50, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test7: No ack on data byte 5");
            send_byte(8'h60, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test7: No ack on data byte 6");
            send_byte(8'h70, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test7: No ack on data byte 7");
            send_byte(8'h80, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test7: No ack on data byte 8");
            send_byte(8'h90, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test7: No ack on data byte 9");
            send_byte(8'hA0, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test7: No ack on data byte 10");
            // Stop
            gen_stop();
            // Verify the last few bytes (addresses wrap)
            // After wrap: 0->10, 1->20, 2->30, 3->40, 0->50, 1->60, 2->70, 3->80, 0->90, 1->A0
            expected_mem[0] = 8'h90;
            expected_mem[1] = 8'hA0;
            expected_mem[2] = 8'h70;
            expected_mem[3] = 8'h80;
            check_mem(8'h00, 8'h90);
            check_mem(8'h01, 8'hA0);
            check_mem(8'h02, 8'h70);
            check_mem(8'h03, 8'h80);
        end
        $display("TEST 7 PASSED");
        
        // ============================================
        // TEST 8: read_stop after single byte with immediate new transaction
        // Verify DUT properly returns to idle and can accept new start
        // ============================================
        $display("TEST 8: read_stop then immediate new transaction");
        test_num = 8;
        begin
            reg [7:0] read_val;
            reg ack;
            // Write a value
            do_write(8'h01, 8'hFF);
            // Read it with NACK
            do_read(8'h01, read_val);
            if (read_val !== 8'hFF)
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test8: Read byte mismatch: expected %0h, got %0h", 8'hFF, read_val);
            // Immediately start new write transaction
            gen_start();
            send_byte({7'b001_0000, 1'b0}, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test8: No ack on new slave address after read_stop");
            send_byte(8'h01, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test8: No ack on memory address after read_stop");
            send_byte(8'hEE, ack);
            if (!ack) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test8: No ack on data byte after read_stop");
            gen_stop();
            expected_mem[1] = 8'hEE;
            check_mem(8'h01, 8'hEE);
        end
        $display("TEST 8 PASSED");
        
        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_DATA_ACK_STATE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #(CLK_PERIOD * 1000);
        $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Simulation timeout - tests did not complete");
    end
    
endmodule
