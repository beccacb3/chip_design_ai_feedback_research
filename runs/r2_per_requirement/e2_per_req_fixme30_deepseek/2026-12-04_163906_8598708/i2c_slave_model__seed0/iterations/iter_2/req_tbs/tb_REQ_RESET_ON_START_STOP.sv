`timescale 1ns/1ps

module tb_REQ_RESET_ON_START_STOP;
    // DUT signals
    reg scl;
    wire sda;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA pull-up (default high)
    pullup(sda);
    
    // Task to initialize bus to idle state
    task init_bus;
        begin
            scl = 1;
            // Wait for SDA to settle high via pullup
            #50;
            // Ensure DUT has processed idle state
            #50;
        end
    endtask
    
    // Task to generate start condition
    task start_condition;
        begin
            // SDA high, SCL high (idle)
            #10;
            // SDA goes low while SCL high
            force sda = 0;
            #10;
            // SCL goes low
            scl = 0;
            #10;
            release sda;
        end
    endtask
    
    // Task to generate stop condition
    task stop_condition;
        begin
            // SDA low, SCL low
            #10;
            // SCL goes high
            scl = 1;
            #10;
            // SDA goes high while SCL high
            force sda = 1;
            #10;
            release sda;
        end
    endtask
    
    // Task to check reset behavior after start/stop
    task check_reset_behavior;
        input string condition_name;
        reg ld_sampled;
        begin
            // Wait for DUT to process the condition and update sequential logic
            #30;
            
            // Check that FSM is reset to idle (state = 0)
            if (dut.state !== 3'b000) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: FSM not reset to idle, state = %0d", condition_name, dut.state);
            end
            
            // Check that sda_o is set to 1 (released)
            if (dut.sda_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: sda_o not set to 1, sda_o = %0d", condition_name, dut.sda_o);
            end
            
            // Check that bit counter load signal is asserted
            // ld is a pulse, so sample it during the condition window
            // We need to check that ld was asserted at some point
            // Since we can't easily detect a pulse after the fact, 
            // we check that the bit counter gets loaded on the next clock edge
            // First, verify ld is asserted (it should still be high if we sample early enough)
            // But since we waited 30ns, ld may have already deasserted
            // Instead, check that bit_cnt is 0 after a clock edge
            // Apply a clock edge to allow bit_cnt to load
            scl = 0;
            #10;
            scl = 1;
            #10;
            scl = 0;
            #10;
            
            // Now check bit_cnt is 0 (loaded from ld assertion)
            if (dut.bit_cnt !== 3'b000) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: bit_cnt not reset, bit_cnt = %0d", condition_name, dut.bit_cnt);
            end
            
            // Check that ld was asserted by verifying bit_cnt loaded correctly
            // If ld was not asserted, bit_cnt would not have been loaded
            // We can also check the internal ld signal if it's still high
            // But it's a pulse, so we'll rely on bit_cnt check
        end
    endtask
    
    // Task to check ld assertion during start/stop
    task check_ld_assertion;
        input string condition_name;
        begin
            // Sample ld immediately after the condition
            #5;
            if (dut.ld !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: ld not asserted, ld = %0d", condition_name, dut.ld);
            end
        end
    endtask
    
    // Test 1: Start condition reset
    task test_start_reset;
        begin
            $display("Testing start condition reset...");
            init_bus;
            start_condition;
            check_ld_assertion("start_reset");
            check_reset_behavior("start_reset");
            $display("Start condition reset test passed");
        end
    endtask
    
    // Test 2: Stop condition reset
    task test_stop_reset;
        begin
            $display("Testing stop condition reset...");
            init_bus;
            // First create a start condition to get out of idle
            start_condition;
            #30;
            // Then create a stop condition
            stop_condition;
            check_ld_assertion("stop_reset");
            check_reset_behavior("stop_reset");
            $display("Stop condition reset test passed");
        end
    endtask
    
    // Test 3: Reset after partial transaction (start, then stop)
    task test_partial_transaction_reset;
        begin
            $display("Testing reset after partial transaction...");
            init_bus;
            start_condition;
            #30;
            // Send some bits (partial address)
            force sda = 0;
            #10;
            scl = 0;
            #10;
            scl = 1;
            #10;
            scl = 0;
            #10;
            release sda;
            #10;
            // Now stop condition
            stop_condition;
            check_ld_assertion("partial_transaction_stop");
            check_reset_behavior("partial_transaction_stop");
            $display("Partial transaction reset test passed");
        end
    endtask
    
    // Test 4: Multiple start/stop cycles
    task test_multiple_cycles;
        begin
            integer i;
            $display("Testing multiple start/stop cycles...");
            for (i = 0; i < 3; i++) begin
                init_bus;
                start_condition;
                check_ld_assertion($sformatf("start_cycle_%0d", i));
                check_reset_behavior($sformatf("start_cycle_%0d", i));
                #30;
                stop_condition;
                check_ld_assertion($sformatf("stop_cycle_%0d", i));
                check_reset_behavior($sformatf("stop_cycle_%0d", i));
                #30;
            end
            $display("Multiple start/stop cycles test passed");
        end
    endtask
    
    // Test 5: Reset during data transfer
    task test_reset_during_data;
        begin
            $display("Testing reset during data transfer...");
            init_bus;
            start_condition;
            #30;
            // Simulate being in data state by sending address and data
            // Send address byte (0x20 = 0010_0000, write)
            force sda = 0; // bit 7
            #10; scl = 1; #10; scl = 0; #10;
            force sda = 0; // bit 6
            #10; scl = 1; #10; scl = 0; #10;
            force sda = 1; // bit 5
            #10; scl = 1; #10; scl = 0; #10;
            force sda = 0; // bit 4
            #10; scl = 1; #10; scl = 0; #10;
            force sda = 0; // bit 3
            #10; scl = 1; #10; scl = 0; #10;
            force sda = 0; // bit 2
            #10; scl = 1; #10; scl = 0; #10;
            force sda = 0; // bit 1
            #10; scl = 1; #10; scl = 0; #10;
            force sda = 0; // bit 0 (write)
            #10; scl = 1; #10; scl = 0; #10;
            release sda;
            #30;
            // Now stop condition during data transfer
            stop_condition;
            check_ld_assertion("reset_during_data");
            check_reset_behavior("reset_during_data");
            $display("Reset during data transfer test passed");
        end
    endtask
    
    // Test 6: Verify SDA line is released after reset
    task test_sda_release;
        begin
            $display("Testing SDA line release after reset...");
            init_bus;
            start_condition;
            #30;
            // Force SDA low to simulate slave driving
            force sda = 0;
            #10;
            // Stop condition
            stop_condition;
            #30;
            // Check that SDA is released (high due to pullup)
            if (sda !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] SDA not released after stop, sda = %0d", sda);
            end
            $display("SDA line release test passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_RESET_ON_START_STOP tests...");
        
        // Run all tests
        test_start_reset;
        #50;
        test_stop_reset;
        #50;
        test_partial_transaction_reset;
        #50;
        test_multiple_cycles;
        #50;
        test_reset_during_data;
        #50;
        test_sda_release;
        #50;
        
        // All tests passed
        $display("PASS: [REQ_RESET_ON_START_STOP]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] Testbench timeout");
    end

endmodule
