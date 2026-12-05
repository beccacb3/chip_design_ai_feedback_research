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
    
    // Testbench control
    integer test_count = 0;
    integer error_count = 0;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Task: Reset DUT
    task reset_dut;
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
    
    // Task: Wait for instruction fetch with timeout
    task wait_for_ifetch;
        input int timeout_cycles;
        integer wait_count;
        begin
            wait_count = 0;
            while (iwb_stb_o !== 1) begin
                @(negedge clk_i);
                wait_count++;
                if (wait_count > timeout_cycles) begin
                    $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Timeout waiting for instruction fetch");
                end
            end
            // Provide instruction
            @(negedge clk_i);
            iwb_ack_i = 1;
            @(negedge clk_i);
            iwb_ack_i = 0;
        end
    endtask
    
    // Task: Wait for data access with timeout
    task wait_for_daccess;
        input int timeout_cycles;
        integer wait_count;
        begin
            wait_count = 0;
            while (dwb_stb_o !== 1) begin
                @(negedge clk_i);
                wait_count++;
                if (wait_count > timeout_cycles) begin
                    $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Timeout waiting for data access");
                end
            end
            @(negedge clk_i);
            dwb_ack_i = 1;
            @(negedge clk_i);
            dwb_ack_i = 0;
        end
    endtask
    
    // Task: Wait for interrupt vector fetch
    task wait_for_interrupt_vector;
        input [19:0] expected_vector;
        integer wait_count;
        begin
            wait_count = 0;
            // First wait for context save (data write)
            while (dwb_stb_o !== 1 || dwb_we_o !== 1) begin
                @(negedge clk_i);
                wait_count++;
                if (wait_count > 50) begin
                    $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Context save not occurring");
                end
            end
            // Complete data write
            @(negedge clk_i);
            dwb_ack_i = 1;
            @(negedge clk_i);
            dwb_ack_i = 0;
            
            // Now wait for instruction fetch to vector
            wait_count = 0;
            while (iwb_stb_o !== 1) begin
                @(negedge clk_i);
                wait_count++;
                if (wait_count > 50) begin
                    $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Interrupt vector fetch not occurring");
                end
            end
            
            // Check vector address
            if (iwb_adr_o !== expected_vector) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Interrupt vector address incorrect: expected %h, got %h", 
                       expected_vector, iwb_adr_o);
            end
            
            // Complete instruction fetch
            @(negedge clk_i);
            iwb_ack_i = 1;
            @(negedge clk_i);
            iwb_ack_i = 0;
        end
    endtask
    
    // Task: Check high interrupt pending
    task check_high_interrupt_pending;
        begin
            $display("Checking high interrupt pending...");
            reset_dut;
            
            // Enable high interrupt
            inte_i[7] = 1;
            inte_i[6] = 0;
            
            // Assert high interrupt
            int_i[1] = 1;
            
            // Wait for interrupt handling and vector fetch
            wait_for_interrupt_vector(20'h00008);
            
            int_i[1] = 0;
            test_count++;
        end
    endtask
    
    // Task: Check low interrupt pending
    task check_low_interrupt_pending;
        begin
            $display("Checking low interrupt pending...");
            reset_dut;
            
            // Enable low interrupt
            inte_i[7] = 0;
            inte_i[6] = 1;
            
            // Assert low interrupt
            int_i[0] = 1;
            
            // Wait for interrupt handling and vector fetch
            wait_for_interrupt_vector(20'h00018);
            
            int_i[0] = 0;
            test_count++;
        end
    endtask
    
    // Task: Check high interrupt active (priority)
    task check_high_interrupt_active;
        begin
            $display("Checking high interrupt active...");
            reset_dut;
            
            // Enable both interrupts
            inte_i = 2'b11;
            
            // Assert both interrupts
            int_i = 2'b11;
            
            // Wait for interrupt handling - high priority should be serviced first
            wait_for_interrupt_vector(20'h00008);
            
            int_i = 2'b00;
            test_count++;
        end
    endtask
    
    // Task: Check low interrupt active
    task check_low_interrupt_active;
        begin
            $display("Checking low interrupt active...");
            reset_dut;
            
            // Enable low interrupt only
            inte_i[7] = 0;
            inte_i[6] = 1;
            
            // Assert low interrupt
            int_i[0] = 1;
            
            // Wait for interrupt handling and vector fetch
            wait_for_interrupt_vector(20'h00018);
            
            int_i[0] = 0;
            test_count++;
        end
    endtask
    
    // Task: Check interrupt return
    task check_interrupt_return;
        integer wait_count;
        begin
            $display("Checking interrupt return...");
            reset_dut;
            
            // Enable high interrupt
            inte_i[7] = 1;
            inte_i[6] = 0;
            
            // Assert high interrupt
            int_i[1] = 1;
            
            // Wait for interrupt vector fetch
            wait_for_interrupt_vector(20'h00008);
            
            // Provide return instruction (RETFIE - opcode 0x0009)
            iwb_dat_i = 16'h0009;
            wait_for_ifetch(100);
            
            // Wait for context restore (data read from stack)
            wait_count = 0;
            while (dwb_stb_o !== 1 || dwb_we_o !== 0) begin
                @(negedge clk_i);
                wait_count++;
                if (wait_count > 50) begin
                    $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Context restore not occurring");
                end
            end
            
            // Complete data read
            @(negedge clk_i);
            dwb_ack_i = 1;
            @(negedge clk_i);
            dwb_ack_i = 0;
            
            // Verify normal instruction fetch resumes
            wait_for_ifetch(100);
            
            int_i[1] = 0;
            test_count++;
        end
    endtask
    
    // Task: Check interrupt call save
    task check_interrupt_call_save;
        integer wait_count;
        begin
            $display("Checking interrupt call save...");
            reset_dut;
            
            // Enable high interrupt
            inte_i[7] = 1;
            inte_i[6] = 0;
            
            // Assert high interrupt
            int_i[1] = 1;
            
            // Wait for context save (data write to stack)
            wait_count = 0;
            while (dwb_stb_o !== 1 || dwb_we_o !== 1) begin
                @(negedge clk_i);
                wait_count++;
                if (wait_count > 50) begin
                    $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Context not being saved during interrupt");
                end
            end
            
            // Verify stack write operation
            if (dwb_we_o !== 1) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Stack write not occurring during interrupt save");
            end
            
            // Complete data write
            @(negedge clk_i);
            dwb_ack_i = 1;
            @(negedge clk_i);
            dwb_ack_i = 0;
            
            // Wait for vector fetch
            wait_for_interrupt_vector(20'h00008);
            
            int_i[1] = 0;
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_INTERRUPT_HANDLING tests...");
        
        // Run all tests
        check_high_interrupt_pending;
        check_low_interrupt_pending;
        check_high_interrupt_active;
        check_low_interrupt_active;
        check_interrupt_return;
        check_interrupt_call_save;
        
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
        #200000;
        $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Simulation timeout");
    end
    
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
    
endmodule
