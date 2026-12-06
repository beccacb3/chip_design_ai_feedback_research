`timescale 1ns/1ps

module tb_REQ_INTERRUPT_HANDLING;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic clk_i, rst_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    
    logic wb_clk_o, wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    
    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .wb_clk_o(wb_clk_o),
        .wb_rst_o(wb_rst_o),
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o(iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .clk_i(clk_i),
        .rst_i(rst_i)
    );
    
    // Testbench control
    integer test_count = 0;
    integer error_count = 0;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Task: Reset DUT
    task reset_dut();
        begin
            rst_i = 1;
            int_i = 2'b00;
            inte_i = 2'b00;
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 0;
            dwb_dat_i = 8'h00;
            dwb_ack_i = 0;
            @(negedge clk_i);
            rst_i = 0;
            @(negedge clk_i);
        end
    endtask
    
    // Task: Wait for instruction fetch
    task wait_for_ifetch();
        begin
            // Wait for strobe
            wait(iwb_stb_o == 1);
            // Provide instruction
            @(negedge clk_i);
            iwb_ack_i = 1;
            @(negedge clk_i);
            iwb_ack_i = 0;
        end
    endtask
    
    // Task: Wait for data access
    task wait_for_daccess();
        begin
            wait(dwb_stb_o == 1);
            @(negedge clk_i);
            dwb_ack_i = 1;
            @(negedge clk_i);
            dwb_ack_i = 0;
        end
    endtask
    
    // Task: Check high interrupt pending
    task check_high_interrupt_pending();
        begin
            $display("Checking high interrupt pending...");
            reset_dut();
            
            // Enable high interrupt
            inte_i[7] = 1;
            inte_i[6] = 0;
            
            // Assert high interrupt
            int_i[1] = 1;
            
            // Wait for interrupt handling
            repeat(10) @(negedge clk_i);
            
            // Check that core is in interrupt handling state
            // Verify by checking instruction fetch to interrupt vector
            if (iwb_stb_o !== 1) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] High interrupt not triggering instruction fetch");
            end
            
            // Check interrupt vector address (high priority vector)
            if (iwb_adr_o !== 20'h00008) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] High interrupt vector address incorrect: %h", iwb_adr_o);
            end
            
            int_i[1] = 0;
            test_count++;
        end
    endtask
    
    // Task: Check low interrupt pending
    task check_low_interrupt_pending();
        begin
            $display("Checking low interrupt pending...");
            reset_dut();
            
            // Enable low interrupt
            inte_i[7] = 0;
            inte_i[6] = 1;
            
            // Assert low interrupt
            int_i[0] = 1;
            
            // Wait for interrupt handling
            repeat(10) @(negedge clk_i);
            
            // Check that core is in interrupt handling state
            if (iwb_stb_o !== 1) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Low interrupt not triggering instruction fetch");
            end
            
            // Check interrupt vector address (low priority vector)
            if (iwb_adr_o !== 20'h00018) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Low interrupt vector address incorrect: %h", iwb_adr_o);
            end
            
            int_i[0] = 0;
            test_count++;
        end
    endtask
    
    // Task: Check high interrupt active
    task check_high_interrupt_active();
        begin
            $display("Checking high interrupt active...");
            reset_dut();
            
            // Enable both interrupts
            inte_i = 2'b11;
            
            // Assert both interrupts
            int_i = 2'b11;
            
            // Wait for interrupt handling
            repeat(10) @(negedge clk_i);
            
            // High priority should be serviced first
            if (iwb_stb_o !== 1) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] High interrupt not active when both pending");
            end
            
            // Check high interrupt vector
            if (iwb_adr_o !== 20'h00008) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] High interrupt not prioritized: %h", iwb_adr_o);
            end
            
            int_i = 2'b00;
            test_count++;
        end
    endtask
    
    // Task: Check low interrupt active
    task check_low_interrupt_active();
        begin
            $display("Checking low interrupt active...");
            reset_dut();
            
            // Enable low interrupt only
            inte_i[7] = 0;
            inte_i[6] = 1;
            
            // Assert low interrupt
            int_i[0] = 1;
            
            // Wait for interrupt handling
            repeat(10) @(negedge clk_i);
            
            // Check low interrupt vector
            if (iwb_adr_o !== 20'h00018) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Low interrupt vector incorrect: %h", iwb_adr_o);
            end
            
            int_i[0] = 0;
            test_count++;
        end
    endtask
    
    // Task: Check interrupt return
    task check_interrupt_return();
        begin
            $display("Checking interrupt return...");
            reset_dut();
            
            // Enable high interrupt
            inte_i[7] = 1;
            inte_i[6] = 0;
            
            // Assert high interrupt
            int_i[1] = 1;
            
            // Wait for interrupt vector fetch
            repeat(10) @(negedge clk_i);
            
            // Provide return instruction (RETFIE)
            iwb_dat_i = 16'h0009; // Example RETFIE opcode
            wait_for_ifetch();
            
            // Check that core returns to normal execution
            repeat(5) @(negedge clk_i);
            
            // Verify normal instruction fetch resumes
            if (iwb_stb_o !== 1) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Core not returning to normal execution after interrupt");
            end
            
            int_i[1] = 0;
            test_count++;
        end
    endtask
    
    // Task: Check interrupt call save
    task check_interrupt_call_save();
        begin
            $display("Checking interrupt call save...");
            reset_dut();
            
            // Enable high interrupt
            inte_i[7] = 1;
            inte_i[6] = 0;
            
            // Assert high interrupt
            int_i[1] = 1;
            
            // Wait for interrupt handling
            repeat(10) @(negedge clk_i);
            
            // Check that context is saved (stack operations)
            // Verify stack pointer is being used
            if (dwb_stb_o !== 1) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Context not being saved during interrupt");
            end
            
            // Check stack write operation
            if (dwb_we_o !== 1) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Stack write not occurring during interrupt save");
            end
            
            int_i[1] = 0;
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_INTERRUPT_HANDLING tests...");
        
        // Run all tests
        check_high_interrupt_pending();
        check_low_interrupt_pending();
        check_high_interrupt_active();
        check_low_interrupt_active();
        check_interrupt_return();
        check_interrupt_call_save();
        
        // Report results
        if (error_count == 0) begin
            $display("PASS: [REQ_INTERRUPT_HANDLING]");
            $display("ALL TESTS PASSED");
            $finish;
        end else begin
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] %0d tests failed", error_count);
        end
    end
    
    // Watchdog for simulation timeout
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Simulation timeout");
    end
    
endmodule
