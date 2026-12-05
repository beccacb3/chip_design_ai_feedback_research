`timescale 1ns/1ps

module tb_REQ_GMA_ACK_STATE;
    // DUT signals
    reg scl;
    wire sda;
    
    // Testbench control
    reg sda_drive;
    reg sda_enable;
    wire sda_net;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda_net)
    );
    
    // SDA tri-state control
    assign sda_net = sda_enable ? sda_drive : 1'bz;
    
    // Internal monitoring signals
    logic [2:0] state_monitor;
    logic [2:0] bit_cnt_monitor;
    
    // Monitor DUT internal signals
    assign state_monitor = dut.state;
    assign bit_cnt_monitor = dut.bit_cnt;
    
    // Clock generation
    initial begin
        scl = 1;
        forever #5 scl = ~scl;
    end
    
    // Task: Initialize bus
    task init_bus;
        begin
            sda_enable = 0;
            sda_drive = 1;
            #10;
        end
    endtask
    
    // Task: Generate start condition
    task start_condition;
        begin
            sda_enable = 1;
            sda_drive = 1;
            #2;
            sda_drive = 0;
            #2;
            scl = 0;
            #2;
        end
    endtask
    
    // Task: Generate stop condition
    task stop_condition;
        begin
            sda_enable = 1;
            sda_drive = 0;
            #2;
            scl = 1;
            #2;
            sda_drive = 1;
            #2;
            scl = 0;
            #2;
        end
    endtask
    
    // Task: Send byte on I2C bus
    task send_byte(input [7:0] data);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                sda_enable = 1;
                sda_drive = data[i];
                #2;
                scl = 1;
                #5;
                scl = 0;
                #2;
            end
        end
    endtask
    
    // Task: Release SDA for slave to drive
    task release_sda;
        begin
            sda_enable = 0;
            #2;
        end
    endtask
    
    // Task: Check ACK from slave
    task check_ack(input string context);
        begin
            #2;
            if (sda_net !== 0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Expected ACK during %s", context);
            end
            #2;
        end
    endtask
    
    // Task: Generate clock pulse for ACK
    task ack_clock;
        begin
            scl = 1;
            #5;
            scl = 0;
            #2;
        end
    endtask
    
    // Task: Write operation to trigger gma_ack state
    task perform_write_operation;
        begin
            // Start condition
            start_condition;
            
            // Send address with write bit (0)
            send_byte(8'h20); // 7'b001_0000 + 0
            release_sda;
            check_ack("address write");
            ack_clock;
            
            // Send memory address
            send_byte(8'h00);
            release_sda;
            check_ack("memory address");
            ack_clock;
            
            // At this point, DUT should be in gma_ack state
            #2;
            if (state_monitor !== 3'b011) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] DUT not in gma_ack state after memory address ACK");
            end
            
            // Send data byte
            send_byte(8'hAA);
            release_sda;
            check_ack("data write");
            ack_clock;
            
            // Stop condition
            stop_condition;
        end
    endtask
    
    // Task: Perform write operation and check gma_ack to data transition
    task check_gma_ack_to_data_transition;
        begin
            // Start condition
            start_condition;
            
            // Send address with write bit (0)
            send_byte(8'h20);
            release_sda;
            check_ack("address write");
            ack_clock;
            
            // Send memory address
            send_byte(8'h00);
            release_sda;
            check_ack("memory address");
            
            // Check gma_ack state during ACK clock
            scl = 1;
            #2;
            if (state_monitor !== 3'b011) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] DUT not in gma_ack state during ACK clock");
            end
            
            // Complete ACK clock
            #3;
            scl = 0;
            #2;
            
            // Check transition to data state
            if (state_monitor !== 3'b100) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] DUT not in data state after gma_ack");
            end
            
            // Check bit counter reloaded to 0
            if (bit_cnt_monitor !== 3'b000) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Bit counter not reloaded after gma_ack");
            end
            
            // Send data byte to complete operation
            send_byte(8'hAA);
            release_sda;
            check_ack("data write");
            ack_clock;
            
            // Stop condition
            stop_condition;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        init_bus;
        #10;
        
        // Test 1: Verify transition from gma_ack to data state
        $display("Test 1: Checking gma_ack to data state transition");
        check_gma_ack_to_data_transition;
        
        // After stop condition, DUT should return to idle
        #10;
        if (state_monitor !== 3'b000) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] DUT not in idle state after stop condition");
        end
        
        // Test 2: Verify bit counter reload after gma_ack
        $display("Test 2: Checking bit counter reload after gma_ack");
        check_gma_ack_to_data_transition;
        
        // Test 3: Verify multiple write operations work correctly
        $display("Test 3: Checking multiple write operations");
        check_gma_ack_to_data_transition;
        check_gma_ack_to_data_transition;
        
        // Test 4: Verify read operation also transitions correctly
        $display("Test 4: Checking read operation transition");
        begin
            // Start condition
            start_condition;
            
            // Send address with read bit (1)
            send_byte(8'h21); // 7'b001_0000 + 1
            release_sda;
            check_ack("address read");
            ack_clock;
            
            // Send memory address
            send_byte(8'h00);
            release_sda;
            check_ack("memory address read");
            
            // Check gma_ack state during ACK clock
            scl = 1;
            #2;
            if (state_monitor !== 3'b011) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] DUT not in gma_ack state for read operation");
            end
            
            // Complete ACK clock
            #3;
            scl = 0;
            #2;
            
            // Check transition to data state
            if (state_monitor !== 3'b100) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] DUT not in data state after gma_ack for read");
            end
            
            // Check bit counter reloaded
            if (bit_cnt_monitor !== 3'b000) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Bit counter not reloaded for read operation");
            end
            
            // Stop condition
            stop_condition;
        end
        
        // Test 5: Verify gma_ack state timing with different memory address
        $display("Test 5: Checking gma_ack state timing with different address");
        begin
            // Start condition
            start_condition;
            
            // Send address with write bit
            send_byte(8'h20);
            release_sda;
            check_ack("address write timing");
            ack_clock;
            
            // Send memory address
            send_byte(8'h01);
            release_sda;
            check_ack("memory address timing");
            
            // Check state during ACK clock
            scl = 1;
            #2;
            if (state_monitor !== 3'b011) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] DUT not in gma_ack state during ACK clock");
            end
            #3;
            scl = 0;
            #2;
            
            // After ACK clock, should transition to data state
            if (state_monitor !== 3'b100) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] DUT not in data state after ACK clock");
            end
            
            // Check bit counter reloaded
            if (bit_cnt_monitor !== 3'b000) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Bit counter not reloaded after ACK clock");
            end
            
            // Send data byte to complete operation
            send_byte(8'hBB);
            release_sda;
            check_ack("data write timing");
            ack_clock;
            
            // Stop condition
            stop_condition;
        end
        
        // All tests passed
        $display("PASS: [REQ_GMA_ACK_STATE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Testbench timeout");
    end

endmodule
