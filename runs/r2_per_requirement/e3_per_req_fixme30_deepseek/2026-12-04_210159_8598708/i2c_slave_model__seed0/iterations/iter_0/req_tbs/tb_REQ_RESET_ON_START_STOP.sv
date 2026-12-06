`timescale 1ns/1ps

module tb_REQ_RESET_ON_START_STOP;
    // DUT signals
    reg scl;
    wire sda;
    
    // Testbench control
    reg sda_drive;
    reg sda_enable;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA tri-state buffer
    assign sda = sda_enable ? sda_drive : 1'bz;
    
    // Internal DUT signals for monitoring (using hierarchical references)
    wire [2:0] dut_state = dut.state;
    wire dut_sda_o = dut.sda_o;
    wire dut_ld = dut.ld;
    wire dut_i2c_reset = dut.i2c_reset;
    
    // Clock generation
    initial begin
        scl = 1'b1;
        forever #5 scl = ~scl;
    end
    
    // Task to initialize bus
    task init_bus();
        begin
            sda_enable = 1'b1;
            sda_drive = 1'b1;
            #10;
        end
    endtask
    
    // Task to generate start condition
    task start_condition();
        begin
            @(negedge scl);
            sda_drive = 1'b0;
            #1;
            @(negedge scl);
        end
    endtask
    
    // Task to generate stop condition
    task stop_condition();
        begin
            @(negedge scl);
            sda_drive = 1'b0;
            #1;
            @(negedge scl);
            sda_drive = 1'b1;
            #1;
            @(negedge scl);
        end
    endtask
    
    // Task to release SDA
    task release_sda();
        begin
            sda_enable = 1'b0;
            #1;
        end
    endtask
    
    // Task to check reset condition after start
    task check_start_reset();
        begin
            // Wait for start condition to be processed
            #10;
            
            // Check FSM state is idle
            if (dut_state !== 3'b000) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] FSM not reset to idle after start condition. State = %b", dut_state);
            end
            
            // Check SDA output is released (sda_o = 1)
            if (dut_sda_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] sda_o not set to 1 after start condition. sda_o = %b", dut_sda_o);
            end
            
            // Check bit counter load signal is asserted
            if (dut_ld !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] ld not asserted after start condition. ld = %b", dut_ld);
            end
        end
    endtask
    
    // Task to check reset condition after stop
    task check_stop_reset();
        begin
            // Wait for stop condition to be processed
            #10;
            
            // Check FSM state is idle
            if (dut_state !== 3'b000) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] FSM not reset to idle after stop condition. State = %b", dut_state);
            end
            
            // Check SDA output is released (sda_o = 1)
            if (dut_sda_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] sda_o not set to 1 after stop condition. sda_o = %b", dut_sda_o);
            end
            
            // Check bit counter load signal is asserted
            if (dut_ld !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] ld not asserted after stop condition. ld = %b", dut_ld);
            end
        end
    endtask
    
    // Task to put DUT in non-idle state before testing reset
    task put_dut_in_non_idle_state();
        begin
            // Send a partial address byte to move FSM out of idle
            // Send 4 bits of address (not complete byte)
            repeat (4) begin
                @(negedge scl);
                sda_drive = 1'b0;  // Send zeros
                #1;
            end
            
            // Wait for FSM to process
            #10;
            
            // Verify we're not in idle state
            if (dut_state === 3'b000) begin
                $display("Note: DUT still in idle state after partial address");
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        init_bus();
        #20;
        
        // Test 1: Start condition reset
        $display("Testing start condition reset...");
        put_dut_in_non_idle_state();
        start_condition();
        check_start_reset();
        $display("Start condition reset check passed");
        
        // Reset bus for next test
        init_bus();
        #20;
        
        // Test 2: Stop condition reset
        $display("Testing stop condition reset...");
        put_dut_in_non_idle_state();
        stop_condition();
        check_stop_reset();
        $display("Stop condition reset check passed");
        
        // Test 3: Start condition reset from idle state
        $display("Testing start condition reset from idle...");
        init_bus();
        #10;
        start_condition();
        check_start_reset();
        $display("Start condition reset from idle passed");
        
        // Test 4: Stop condition reset from idle state
        $display("Testing stop condition reset from idle...");
        init_bus();
        #10;
        stop_condition();
        check_stop_reset();
        $display("Stop condition reset from idle passed");
        
        // Test 5: Multiple start/stop conditions
        $display("Testing multiple start/stop conditions...");
        init_bus();
        #10;
        
        // Start, then stop, then start again
        start_condition();
        check_start_reset();
        #10;
        stop_condition();
        check_stop_reset();
        #10;
        start_condition();
        check_start_reset();
        $display("Multiple start/stop conditions passed");
        
        // All tests passed
        $display("PASS: [REQ_RESET_ON_START_STOP]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] Testbench timeout");
    end

endmodule
