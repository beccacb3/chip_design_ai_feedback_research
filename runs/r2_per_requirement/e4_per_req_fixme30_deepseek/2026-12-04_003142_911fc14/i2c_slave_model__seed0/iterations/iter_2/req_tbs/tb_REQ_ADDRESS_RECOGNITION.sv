`timescale 1ns/1ps

module tb_REQ_ADDRESS_RECOGNITION;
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
    
    // SDA tri-state buffer
    assign sda_net = sda_enable ? sda_drive : 1'bz;
    
    // Internal monitoring
    reg [7:0] sr_monitor;
    reg [2:0] state_monitor;
    reg my_adr_monitor;
    reg rw_monitor;
    reg sda_o_monitor;
    
    // Monitor DUT internals (hierarchical reference)
    always @(posedge scl) begin
        sr_monitor = dut.sr;
        state_monitor = dut.state;
        my_adr_monitor = dut.my_adr;
        rw_monitor = dut.rw;
        sda_o_monitor = dut.sda_o;
    end
    
    // Clock generation
    initial begin
        scl = 1;
        forever #5 scl = ~scl;
    end
    
    // Test sequence
    initial begin
        // Initialize
        sda_drive = 1;
        sda_enable = 1;
        #10;
        
        // Test 1: Address match with write operation
        $display("Test 1: Address match with write");
        i2c_start();
        send_byte(8'b001_0000_0); // Address 0x10 + write bit
        check_ack("Address write ack");
        check_state(3'b001, "slave_ack state");
        check_my_adr(1, "Address match");
        check_rw(0, "Write operation");
        i2c_stop();
        #20;
        
        // Test 2: Address match with read operation
        $display("Test 2: Address match with read");
        i2c_start();
        send_byte(8'b001_0000_1); // Address 0x10 + read bit
        check_ack("Address read ack");
        check_state(3'b001, "slave_ack state");
        check_my_adr(1, "Address match");
        check_rw(1, "Read operation");
        i2c_stop();
        #20;
        
        // Test 3: Address mismatch
        $display("Test 3: Address mismatch");
        i2c_start();
        send_byte(8'b001_0001_0); // Address 0x11 + write bit
        check_no_ack("Address mismatch no ack");
        check_state(3'b000, "idle state");
        check_my_adr(0, "Address mismatch");
        i2c_stop();
        #20;
        
        // Test 4: Address mismatch with read
        $display("Test 4: Address mismatch with read");
        i2c_start();
        send_byte(8'b001_0001_1); // Address 0x11 + read bit
        check_no_ack("Address mismatch no ack");
        check_state(3'b000, "idle state");
        check_my_adr(0, "Address mismatch");
        i2c_stop();
        #20;
        
        // Test 5: Address match with different address (0x11)
        $display("Test 5: Address match with different address");
        // Reconfigure DUT parameter for this test
        // Note: Since we can't change parameter at runtime, we'll use the same address
        // This test verifies the configured address is used
        i2c_start();
        send_byte(8'b001_0000_0); // Address 0x10 + write bit
        check_ack("Address write ack");
        check_my_adr(1, "Address match");
        i2c_stop();
        #20;
        
        // Test 6: Verify SDA is driven low during ack
        $display("Test 6: SDA low during ack");
        i2c_start();
        send_byte(8'b001_0000_0); // Address 0x10 + write bit
        #1;
        if (sda_net !== 0) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] SDA not driven low during acknowledge");
        end
        i2c_stop();
        #20;
        
        // Test 7: Verify SDA is high during no-ack
        $display("Test 7: SDA high during no-ack");
        i2c_start();
        send_byte(8'b001_0001_0); // Address 0x11 + write bit
        #1;
        if (sda_net !== 1) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] SDA not high during no-ack");
        end
        i2c_stop();
        #20;
        
        // Test 8: Verify bit counter resets after address byte
        $display("Test 8: Bit counter reset after address byte");
        i2c_start();
        send_byte(8'b001_0000_0); // Address 0x10 + write bit
        #1;
        if (dut.bit_cnt !== 3'b000) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Bit counter not reset after address byte");
        end
        i2c_stop();
        #20;
        
        // Test 9: Verify shift register contains correct address
        $display("Test 9: Shift register content");
        i2c_start();
        send_byte(8'b001_0000_0); // Address 0x10 + write bit
        #1;
        if (sr_monitor !== 8'b001_0000_0) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Shift register content mismatch");
        end
        i2c_stop();
        #20;
        
        // Test 10: Verify state transitions after ack
        $display("Test 10: State transition after ack");
        i2c_start();
        send_byte(8'b001_0000_0); // Address 0x10 + write bit
        #1;
        // After ack, should transition to get_mem_adr for write
        #10;
        if (state_monitor !== 3'b010) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] State not transitioned to get_mem_adr after ack");
        end
        i2c_stop();
        #20;
        
        $display("PASS: [REQ_ADDRESS_RECOGNITION]");
        $finish;
    end
    
    // Task: Generate I2C start condition
    task i2c_start;
        begin
            sda_drive = 1;
            sda_enable = 1;
            #2;
            sda_drive = 0;
            #2;
            scl = 0;
            #2;
        end
    endtask
    
    // Task: Generate I2C stop condition
    task i2c_stop;
        begin
            sda_drive = 0;
            sda_enable = 1;
            #2;
            scl = 1;
            #2;
            sda_drive = 1;
            #2;
        end
    endtask
    
    // Task: Send a byte on I2C bus
    task send_byte(input [7:0] data);
        integer i;
        begin
            scl = 0;
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                sda_enable = 1;
                #2;
                scl = 1;
                #5;
                scl = 0;
                #2;
            end
            // Release SDA for ack
            sda_enable = 0;
            #2;
            // Wait for DUT to drive SDA low (if acknowledging)
            #10;
            scl = 1;
            #5;
            scl = 0;
            #2;
        end
    endtask
    
    // Task: Check acknowledge (SDA low)
    task check_ack(input string msg);
        begin
            #1;
            if (sda_net !== 0) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] %s - Expected ACK (SDA low)", msg);
            end
        end
    endtask
    
    // Task: Check no acknowledge (SDA high)
    task check_no_ack(input string msg);
        begin
            #1;
            if (sda_net !== 1) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] %s - Expected NACK (SDA high)", msg);
            end
        end
    endtask
    
    // Task: Check FSM state
    task check_state(input [2:0] expected, input string msg);
        begin
            #1;
            if (state_monitor !== expected) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] %s - Expected state %b, got %b", msg, expected, state_monitor);
            end
        end
    endtask
    
    // Task: Check my_adr signal
    task check_my_adr(input expected, input string msg);
        begin
            #1;
            if (my_adr_monitor !== expected) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] %s - Expected my_adr=%0d, got %0d", msg, expected, my_adr_monitor);
            end
        end
    endtask
    
    // Task: Check R/W bit
    task check_rw(input expected, input string msg);
        begin
            #1;
            if (rw_monitor !== expected) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] %s - Expected rw=%0d, got %0d", msg, expected, rw_monitor);
            end
        end
    endtask
    
endmodule
