`timescale 1ns/1ps

module tb_REQ_WRITE_DATA_STORAGE;
    // DUT interface
    logic scl = 1;
    wire sda;
    logic sda_drive = 1'bz;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA bidirectional control
    assign sda = sda_drive;
    
    // Testbench signals
    logic [7:0] mem_expected [0:3];
    logic [7:0] read_data;
    logic [7:0] write_data;
    logic [7:0] mem_addr;
    logic [7:0] received_byte;
    
    // I2C timing parameters - increased for DUT internal delays
    localparam HALF_PERIOD = 10;
    localparam SETUP_TIME = 5;
    localparam HOLD_TIME = 5;
    
    // Tasks
    task i2c_start();
        begin
            // Ensure SDA is high and stable
            sda_drive = 1'b1;
            #(HALF_PERIOD * 2);
            scl = 1;
            #(HALF_PERIOD * 2);
            // Start condition: SDA falls while SCL is high
            sda_drive = 1'b0;
            #(HALF_PERIOD * 2);
            scl = 0;
            #HALF_PERIOD;
        end
    endtask
    
    task i2c_stop();
        begin
            // Ensure SDA is low
            sda_drive = 1'b0;
            #(HALF_PERIOD * 2);
            scl = 1;
            #(HALF_PERIOD * 2);
            // Stop condition: SDA rises while SCL is high
            sda_drive = 1'b1;
            #(HALF_PERIOD * 2);
            scl = 0;
            #HALF_PERIOD;
        end
    endtask
    
    task send_byte(input [7:0] data);
        int i;
        begin
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                #SETUP_TIME;
                scl = 1;
                #HALF_PERIOD;
                scl = 0;
                #HALF_PERIOD;
            end
        end
    endtask
    
    task send_ack();
        begin
            sda_drive = 1'b0;
            #SETUP_TIME;
            scl = 1;
            #HALF_PERIOD;
            scl = 0;
            #HALF_PERIOD;
            sda_drive = 1'bz;
        end
    endtask
    
    task send_nack();
        begin
            sda_drive = 1'b1;
            #SETUP_TIME;
            scl = 1;
            #HALF_PERIOD;
            scl = 0;
            #HALF_PERIOD;
            sda_drive = 1'bz;
        end
    endtask
    
    task read_ack(output logic ack);
        begin
            sda_drive = 1'bz;
            #SETUP_TIME;
            scl = 1;
            #HALF_PERIOD;
            ack = sda;
            scl = 0;
            #HALF_PERIOD;
        end
    endtask
    
    task read_byte(output logic [7:0] data);
        int i;
        begin
            sda_drive = 1'bz;
            for (i = 7; i >= 0; i--) begin
                #SETUP_TIME;
                scl = 1;
                #HALF_PERIOD;
                data[i] = sda;
                scl = 0;
                #HALF_PERIOD;
            end
        end
    endtask
    
    // Test scenario: write_data_complete
    task test_write_data_complete();
        logic ack;
        logic [7:0] test_data;
        begin
            $display("Testing write_data_complete scenario...");
            
            // Initialize expected memory
            for (int i = 0; i < 4; i++) mem_expected[i] = 8'h00;
            
            // Write operation: address + write bit
            i2c_start();
            send_byte({7'b001_0000, 1'b0}); // Address + write
            read_ack(ack);
            if (!ack) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for address");
            
            // Send memory address
            mem_addr = 8'h02;
            send_byte(mem_addr);
            read_ack(ack);
            if (!ack) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for memory address");
            
            // Send data byte
            test_data = 8'hA5;
            send_byte(test_data);
            read_ack(ack);
            if (!ack) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for data byte");
            
            // Wait for DUT to process and store data
            #20;
            
            // Verify data stored in memory
            if (dut.mem[mem_addr] !== test_data) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Data not stored correctly. Expected %h, got %h", test_data, dut.mem[mem_addr]);
            end
            
            // Verify memory address incremented
            if (dut.mem_adr !== (mem_addr + 1)) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Memory address not incremented. Expected %h, got %h", mem_addr+1, dut.mem_adr);
            end
            
            // Verify state is data_ack
            if (dut.state !== dut.data_ack) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] State not data_ack. Expected %h, got %h", dut.data_ack, dut.state);
            end
            
            // Stop condition
            i2c_stop();
            #20;
            
            // Verify memory content via read operation
            i2c_start();
            send_byte({7'b001_0000, 1'b0}); // Address + write
            read_ack(ack);
            send_byte(mem_addr);
            read_ack(ack);
            i2c_start(); // Repeated start
            send_byte({7'b001_0000, 1'b1}); // Address + read
            read_ack(ack);
            read_byte(read_data);
            send_nack();
            i2c_stop();
            
            if (read_data !== test_data) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Readback verification failed. Expected %h, got %h", test_data, read_data);
            end
            
            $display("write_data_complete scenario passed");
        end
    endtask
    
    // Test scenario: write_data_in_progress
    task test_write_data_in_progress();
        logic ack;
        logic [7:0] test_data1, test_data2;
        begin
            $display("Testing write_data_in_progress scenario...");
            
            // Write multiple bytes to verify sequential storage
            i2c_start();
            send_byte({7'b001_0000, 1'b0}); // Address + write
            read_ack(ack);
            if (!ack) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for address");
            
            // Send memory address
            mem_addr = 8'h00;
            send_byte(mem_addr);
            read_ack(ack);
            if (!ack) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for memory address");
            
            // Send first data byte
            test_data1 = 8'h11;
            send_byte(test_data1);
            read_ack(ack);
            if (!ack) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for first data byte");
            
            // Wait for DUT to process
            #20;
            
            // Verify first byte stored
            if (dut.mem[mem_addr] !== test_data1) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] First data byte not stored correctly");
            end
            
            // Send second data byte
            test_data2 = 8'h22;
            send_byte(test_data2);
            read_ack(ack);
            if (!ack) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for second data byte");
            
            // Wait for DUT to process
            #20;
            
            // Verify second byte stored at incremented address
            if (dut.mem[mem_addr+1] !== test_data2) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Second data byte not stored at incremented address");
            end
            
            // Verify memory address incremented twice
            if (dut.mem_adr !== (mem_addr + 2)) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Memory address not incremented correctly after multiple writes");
            end
            
            // Stop condition
            i2c_stop();
            #20;
            
            // Verify both bytes via read operation
            i2c_start();
            send_byte({7'b001_0000, 1'b0}); // Address + write
            read_ack(ack);
            send_byte(mem_addr);
            read_ack(ack);
            i2c_start(); // Repeated start
            send_byte({7'b001_0000, 1'b1}); // Address + read
            read_ack(ack);
            read_byte(read_data);
            send_ack();
            if (read_data !== test_data1) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Readback of first byte failed. Expected %h, got %h", test_data1, read_data);
            end
            read_byte(read_data);
            send_nack();
            i2c_stop();
            if (read_data !== test_data2) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Readback of second byte failed. Expected %h, got %h", test_data2, read_data);
            end
            
            $display("write_data_in_progress scenario passed");
        end
    endtask
    
    // Test boundary conditions
    task test_boundary_conditions();
        logic ack;
        logic [7:0] test_data;
        begin
            $display("Testing boundary conditions...");
            
            // Test write to last memory address (0x03)
            i2c_start();
            send_byte({7'b001_0000, 1'b0});
            read_ack(ack);
            send_byte(8'h03);
            read_ack(ack);
            test_data = 8'hFF;
            send_byte(test_data);
            read_ack(ack);
            #20;
            
            // Verify data stored at address 0x03
            if (dut.mem[8'h03] !== test_data) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Boundary write failed at address 0x03");
            end
            
            // Verify address increments
            if (dut.mem_adr !== 8'h04) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Address increment after boundary write incorrect");
            end
            
            i2c_stop();
            #20;
            
            // Test write with all zeros
            i2c_start();
            send_byte({7'b001_0000, 1'b0});
            read_ack(ack);
            send_byte(8'h01);
            read_ack(ack);
            test_data = 8'h00;
            send_byte(test_data);
            read_ack(ack);
            #20;
            
            if (dut.mem[8'h01] !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Zero data write failed");
            end
            
            i2c_stop();
            #20;
            
            $display("Boundary conditions passed");
        end
    endtask
    
    // Test data integrity with multiple patterns
    task test_data_patterns();
        logic ack;
        logic [7:0] test_data;
        begin
            $display("Testing data patterns...");
            
            // Test with alternating pattern
            i2c_start();
            send_byte({7'b001_0000, 1'b0});
            read_ack(ack);
            send_byte(8'h00);
            read_ack(ack);
            test_data = 8'hAA;
            send_byte(test_data);
            read_ack(ack);
            #20;
            
            if (dut.mem[8'h00] !== 8'hAA) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Alternating pattern write failed");
            end
            
            i2c_stop();
            #20;
            
            // Test with 0x55 pattern
            i2c_start();
            send_byte({7'b001_0000, 1'b0});
            read_ack(ack);
            send_byte(8'h01);
            read_ack(ack);
            test_data = 8'h55;
            send_byte(test_data);
            read_ack(ack);
            #20;
            
            if (dut.mem[8'h01] !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] 0x55 pattern write failed");
            end
            
            i2c_stop();
            #20;
            
            $display("Data patterns passed");
        end
    endtask
    
    // Main test flow
    initial begin
        // Initialize
        sda_drive = 1'bz;
        #200;
        
        // Run all test scenarios
        test_write_data_complete();
        #100;
        test_write_data_in_progress();
        #100;
        test_boundary_conditions();
        #100;
        test_data_patterns();
        #100;
        
        // All tests passed
        $display("PASS: [REQ_WRITE_DATA_STORAGE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Testbench timeout");
    end

endmodule
