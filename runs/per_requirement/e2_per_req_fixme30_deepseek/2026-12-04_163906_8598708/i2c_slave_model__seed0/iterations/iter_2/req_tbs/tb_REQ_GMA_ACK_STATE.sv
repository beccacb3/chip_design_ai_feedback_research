`timescale 1ns/1ps

module tb_REQ_GMA_ACK_STATE;
    // DUT signals
    reg scl;
    wire sda;
    reg sda_drive;
    reg sda_enable;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA tri-state control
    assign sda = sda_enable ? sda_drive : 1'bz;
    
    // Testbench variables
    reg [7:0] read_data;
    reg [7:0] expected_data;
    integer i;
    
    // I2C timing
    localparam HALF_PERIOD = 5;
    localparam SETTLE_TIME = 10;  // Increased settle time for state transitions
    localparam STATE_TRANSITION_TIME = 20;  // Time for gma_ack to data transition
    
    // Task: Initialize bus
    task init_bus;
        begin
            scl = 1'b1;
            sda_enable = 1'b1;
            sda_drive = 1'b1;
            #10;
        end
    endtask
    
    // Task: Generate start condition
    task start_cond;
        begin
            sda_drive = 1'b0;
            #HALF_PERIOD;
            scl = 1'b0;
            #HALF_PERIOD;
        end
    endtask
    
    // Task: Generate stop condition
    task stop_cond;
        begin
            scl = 1'b0;
            sda_drive = 1'b0;
            #HALF_PERIOD;
            scl = 1'b1;
            #HALF_PERIOD;
            sda_drive = 1'b1;
            #HALF_PERIOD;
        end
    endtask
    
    // Task: Send byte (master to slave)
    task send_byte;
        input [7:0] data;
        integer bit_idx;
        begin
            for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                sda_drive = data[bit_idx];
                #HALF_PERIOD;
                scl = 1'b1;
                #HALF_PERIOD;
                scl = 1'b0;
                #HALF_PERIOD;
            end
        end
    endtask
    
    // Task: Read ACK from slave
    task read_ack;
        output ack;
        begin
            sda_enable = 1'b0;
            #HALF_PERIOD;
            scl = 1'b1;
            #HALF_PERIOD;
            ack = sda;
            scl = 1'b0;
            #HALF_PERIOD;
            sda_enable = 1'b1;
            sda_drive = 1'b1;
            #SETTLE_TIME;
        end
    endtask
    
    // Task: Read byte from slave
    task read_byte;
        output [7:0] data;
        integer bit_idx;
        begin
            sda_enable = 1'b0;
            data = 8'b0;
            for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                #HALF_PERIOD;
                scl = 1'b1;
                #HALF_PERIOD;
                data[bit_idx] = sda;
                scl = 1'b0;
                #HALF_PERIOD;
            end
            sda_enable = 1'b1;
            sda_drive = 1'b1;
            #SETTLE_TIME;
        end
    endtask
    
    // Task: Send ACK from master
    task send_ack;
        begin
            sda_drive = 1'b0;
            #HALF_PERIOD;
            scl = 1'b1;
            #HALF_PERIOD;
            scl = 1'b0;
            #HALF_PERIOD;
            sda_drive = 1'b1;
            #SETTLE_TIME;
        end
    endtask
    
    // Task: Send NACK from master
    task send_nack;
        begin
            sda_drive = 1'b1;
            #HALF_PERIOD;
            scl = 1'b1;
            #HALF_PERIOD;
            scl = 1'b0;
            #HALF_PERIOD;
            #SETTLE_TIME;
        end
    endtask
    
    // Task: Write operation (address + mem_addr + data)
    task write_operation;
        input [7:0] mem_addr;
        input [7:0] write_data;
        reg ack;
        begin
            // Send start
            start_cond;
            // Send address with write bit
            send_byte({7'b001_0000, 1'b0});
            read_ack(ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged");
            // Send memory address
            send_byte(mem_addr);
            read_ack(ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address not acknowledged");
            // Wait for gma_ack state transition to complete
            #STATE_TRANSITION_TIME;
            // Send data
            send_byte(write_data);
            read_ack(ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data not acknowledged");
            // Stop
            stop_cond;
        end
    endtask
    
    // Task: Read operation (address + mem_addr + read data)
    task read_operation;
        input [7:0] mem_addr;
        output [7:0] read_data;
        reg ack;
        begin
            // Send start
            start_cond;
            // Send address with write bit
            send_byte({7'b001_0000, 1'b0});
            read_ack(ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged");
            // Send memory address
            send_byte(mem_addr);
            read_ack(ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address not acknowledged");
            // Wait for gma_ack state transition to complete
            #STATE_TRANSITION_TIME;
            // Send repeated start
            start_cond;
            // Send address with read bit
            send_byte({7'b001_0000, 1'b1});
            read_ack(ack);
            if (ack !== 1'b0) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Read address not acknowledged");
            // Read data
            read_byte(read_data);
            send_nack;
            // Stop
            stop_cond;
        end
    endtask
    
    // Test: Verify gma_ack state transition
    task test_gma_ack_state;
        reg ack;
        reg [7:0] test_data;
        begin
            // Test 1: Write operation - verify transition after gma_ack
            $display("Test 1: Write operation - checking gma_ack transition");
            write_operation(8'h00, 8'hA5);
            
            // Test 2: Read operation - verify transition after gma_ack
            $display("Test 2: Read operation - checking gma_ack transition");
            read_operation(8'h00, test_data);
            if (test_data !== 8'hA5) 
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Read data mismatch after gma_ack transition");
            
            // Test 3: Multiple write operations to verify consistent behavior
            $display("Test 3: Multiple write operations");
            write_operation(8'h01, 8'h5A);
            write_operation(8'h02, 8'hFF);
            write_operation(8'h03, 8'h00);
            
            // Test 4: Read back all written data
            $display("Test 4: Read back all data");
            read_operation(8'h01, test_data);
            if (test_data !== 8'h5A) 
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0x01");
            read_operation(8'h02, test_data);
            if (test_data !== 8'hFF) 
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0x02");
            read_operation(8'h03, test_data);
            if (test_data !== 8'h00) 
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0x03");
            
            // Test 5: Verify transition with different memory addresses
            $display("Test 5: Different memory addresses");
            write_operation(8'h10, 8'h12);
            read_operation(8'h10, test_data);
            if (test_data !== 8'h12) 
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0x10");
            
            // Test 6: Verify transition with boundary addresses
            $display("Test 6: Boundary addresses");
            write_operation(8'h00, 8'h01);
            write_operation(8'hFF, 8'h02);
            read_operation(8'h00, test_data);
            if (test_data !== 8'h01) 
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0x00");
            read_operation(8'hFF, test_data);
            if (test_data !== 8'h02) 
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0xFF");
            
            // Test 7: Verify transition with all data patterns
            $display("Test 7: All data patterns");
            write_operation(8'h20, 8'h00);
            write_operation(8'h21, 8'hFF);
            write_operation(8'h22, 8'h55);
            write_operation(8'h23, 8'hAA);
            read_operation(8'h20, test_data);
            if (test_data !== 8'h00) 
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0x20");
            read_operation(8'h21, test_data);
            if (test_data !== 8'hFF) 
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0x21");
            read_operation(8'h22, test_data);
            if (test_data !== 8'h55) 
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0x22");
            read_operation(8'h23, test_data);
            if (test_data !== 8'hAA) 
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data mismatch at address 0x23");
        end
    endtask
    
    // Initial block to run tests
    initial begin
        // Initialize
        init_bus;
        
        // Run tests
        test_gma_ack_state;
        
        // All tests passed
        $display("PASS: [REQ_GMA_ACK_STATE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #500000;
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test timeout");
    end

endmodule
