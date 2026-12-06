`timescale 1ns/1ps

module tb_REQ_READ_DATA_PRELOAD;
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
    logic [7:0] mem_data;
    logic [7:0] received_data;
    logic [7:0] mem_addr;
    logic ack_received;
    
    // Tasks
    task i2c_start;
        begin
            sda_drive = 1'b1;
            #1;
            scl = 1'b1;
            #1;
            sda_drive = 1'b0;
            #1;
            scl = 1'b0;
            #1;
        end
    endtask
    
    task i2c_stop;
        begin
            sda_drive = 1'b0;
            #1;
            scl = 1'b1;
            #1;
            sda_drive = 1'b1;
            #1;
        end
    endtask
    
    task send_byte(input [7:0] data);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                #1;
                scl = 1'b1;
                #1;
                scl = 1'b0;
                #1;
            end
        end
    endtask
    
    task send_ack;
        begin
            sda_drive = 1'b0;
            #1;
            scl = 1'b1;
            #1;
            scl = 1'b0;
            #1;
            sda_drive = 1'bz;
        end
    endtask
    
    task send_nack;
        begin
            sda_drive = 1'b1;
            #1;
            scl = 1'b1;
            #1;
            scl = 1'b0;
            #1;
            sda_drive = 1'bz;
        end
    endtask
    
    task receive_byte(output [7:0] data);
        integer i;
        begin
            data = 8'h00;
            sda_drive = 1'bz;
            for (i = 7; i >= 0; i--) begin
                #1;
                scl = 1'b1;
                #1;
                data[i] = sda;
                scl = 1'b0;
                #1;
            end
        end
    endtask
    
    task receive_ack;
        begin
            sda_drive = 1'bz;
            #1;
            scl = 1'b1;
            #1;
            ack_received = ~sda;
            scl = 1'b0;
            #1;
        end
    endtask
    
    // Write operation: address + data
    task write_memory(input [7:0] addr, input [7:0] data);
        begin
            i2c_start();
            send_byte({7'b001_0000, 1'b0}); // Write address
            receive_ack();
            if (!ack_received) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK after address write");
            
            send_byte(addr);
            receive_ack();
            if (!ack_received) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK after memory address");
            
            send_byte(data);
            receive_ack();
            if (!ack_received) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK after data write");
            
            i2c_stop();
            #2;
        end
    endtask
    
    // Read operation: address with R/W=1, then read data directly
    task read_with_preload_check(input [7:0] expected);
        begin
            i2c_start();
            send_byte({7'b001_0000, 1'b1}); // Read address
            receive_ack();
            if (!ack_received) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK after address read");
            
            // Wait for DUT to preload data and start driving SDA
            #2;
            
            // Read data byte - should be preloaded from current memory address
            receive_byte(received_data);
            if (received_data !== expected) 
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch: expected %02h, got %02h", expected, received_data);
            
            send_nack();
            i2c_stop();
            #2;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        sda_drive = 1'bz;
        scl = 1'b1;
        #10;
        
        // Test 1: Write data to memory then read it back
        mem_addr = 8'h00;
        mem_data = 8'hA5;
        write_memory(mem_addr, mem_data);
        
        // Read back and verify preload
        read_with_preload_check(mem_data);
        
        // Test 2: Different address and data
        mem_addr = 8'h01;
        mem_data = 8'h3C;
        write_memory(mem_addr, mem_data);
        read_with_preload_check(mem_data);
        
        // Test 3: Edge case - all zeros
        mem_addr = 8'h02;
        mem_data = 8'h00;
        write_memory(mem_addr, mem_data);
        read_with_preload_check(mem_data);
        
        // Test 4: Edge case - all ones
        mem_addr = 8'h03;
        mem_data = 8'hFF;
        write_memory(mem_addr, mem_data);
        read_with_preload_check(mem_data);
        
        // Test 5: Verify preload happens before first SCL rising edge
        // Write known data
        mem_addr = 8'h00;
        mem_data = 8'h55;
        write_memory(mem_addr, mem_data);
        
        // Start read operation
        i2c_start();
        send_byte({7'b001_0000, 1'b1});
        receive_ack();
        if (!ack_received) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK after address read");
        
        // Wait for DUT to preload data
        #2;
        
        // Check that data is preloaded before first SCL rising edge
        sda_drive = 1'bz;
        #1;
        scl = 1'b1;
        #1;
        // First bit should be MSB of mem_data
        if (sda !== mem_data[7])
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Data not preloaded before first SCL edge");
        scl = 1'b0;
        #1;
        
        // Complete the read
        receive_byte(received_data);
        if (received_data !== mem_data)
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch after preload check");
        
        send_nack();
        i2c_stop();
        #2;
        
        // Test 6: Verify preload for consecutive reads from same address
        mem_addr = 8'h01;
        mem_data = 8'hAA;
        write_memory(mem_addr, mem_data);
        
        // First read
        read_with_preload_check(mem_data);
        
        // Second read from same address
        read_with_preload_check(mem_data);
        
        // Test 7: Verify preload after write to same address
        mem_addr = 8'h02;
        mem_data = 8'h12;
        write_memory(mem_addr, mem_data);
        
        // Read to verify
        read_with_preload_check(mem_data);
        
        // Write new data to same address
        mem_data = 8'h34;
        write_memory(mem_addr, mem_data);
        
        // Read again to verify updated preload
        read_with_preload_check(mem_data);
        
        $display("PASS: [REQ_READ_DATA_PRELOAD]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Test timeout");
    end

endmodule
