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
    
    // Internal DUT signals for monitoring
    wire [2:0] dut_state = dut.state;
    wire dut_sda_o = dut.sda_o;
    wire dut_ld = dut.ld;
    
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
    
    // Task to generate start condition (SDA falls while SCL high)
    task start_condition();
        begin
            @(negedge scl);
            #1;
            sda_drive = 1'b0;  // SDA falls while SCL is high
            #1;
            @(negedge scl);
        end
    endtask
    
    // Task to generate stop condition (SDA rises while SCL high)
    task stop_condition();
        begin
            @(negedge scl);
            #1;
            sda_drive = 1'b0;  // Ensure SDA is low
            #1;
            @(negedge scl);
            #1;
            sda_drive = 1'b1;  // SDA rises while SCL is high
            #1;
            @(negedge scl);
        end
    endtask
    
    // Task to put DUT in non-idle state
    task put_dut_in_non_idle_state();
        begin
            // Send partial address byte to move FSM out of idle
            repeat (4) begin
                @(negedge scl);
                #1;
                sda_drive = 1'b0;
                #1;
            end
            #10;
        end
    endtask
    
    // Task to check reset after start/stop
    task check_reset(string condition_name);
        begin
            // Wait for DUT to process the condition
            #5;
            
            // Check FSM state is idle
            if (dut_state !== 3'b000) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] FSM not reset to idle after %s. State = %b", condition_name, dut_state);
            end
            
            // Check SDA output is released
            if (dut_sda_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] sda_o not set to 1 after %s. sda_o = %b", condition_name, dut_sda_o);
            end
            
            // Check ld is asserted (sample directly after settling)
            if (dut_ld !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] ld not asserted after %s. ld = %b", condition_name, dut_ld);
            end
            
            // Wait for ld to de-assert before next test
            #5;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        init_bus();
        #20;
        
        // Test 1: Start condition reset from non-idle state
        $display("Testing start condition reset from non-idle...");
        put_dut_in_non_idle_state();
        start_condition();
        check_reset("start condition");
        $display("Start condition reset from non-idle passed");
        
        // Reset bus for next test
        init_bus();
        #20;
        
        // Test 2: Stop condition reset from non-idle state
        $display("Testing stop condition reset from non-idle...");
        put_dut_in_non_idle_state();
        stop_condition();
        check_reset("stop condition");
        $display("Stop condition reset from non-idle passed");
        
        // Test 3: Start condition reset from idle state
        $display("Testing start condition reset from idle...");
        init_bus();
        #10;
        start_condition();
        check_reset("start condition from idle");
        $display("Start condition reset from idle passed");
        
        // Test 4: Stop condition reset from idle state
        $display("Testing stop condition reset from idle...");
        init_bus();
        #10;
        stop_condition();
        check_reset("stop condition from idle");
        $display("Stop condition reset from idle passed");
        
        // Test 5: Multiple start/stop conditions
        $display("Testing multiple start/stop conditions...");
        init_bus();
        #10;
        
        // Start, then stop, then start again
        start_condition();
        check_reset("first start condition");
        #10;
        stop_condition();
        check_reset("stop condition after start");
        #10;
        start_condition();
        check_reset("second start condition");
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
