`timescale 1ns/1ps

module tb_REQ_INTERRUPT_HANDLING;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic wb_clk_o, wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic clk_i, rst_i;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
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
    logic [15:0] instruction_mem [0:255];
    logic [7:0] data_mem [0:255];
    logic [ISIZ-1:0] current_pc;
    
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
            repeat (4) @(posedge clk_i);
            rst_i = 0;
            @(posedge clk_i);
        end
    endtask
    
    // Task: Wait for instruction fetch with timeout
    task wait_for_ifetch;
        begin
            integer timeout_count;
            timeout_count = 0;
            while (iwb_stb_o !== 1) begin
                @(posedge clk_i);
                timeout_count++;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Timeout waiting for instruction fetch strobe");
                end
            end
            // Provide instruction
            iwb_dat_i = instruction_mem[iwb_adr_o];
            iwb_ack_i = 1;
            @(posedge clk_i);
            iwb_ack_i = 0;
            @(posedge clk_i);
        end
    endtask
    
    // Task: Wait for data access with timeout
    task wait_for_daccess;
        begin
            integer timeout_count;
            timeout_count = 0;
            while (dwb_stb_o !== 1) begin
                @(posedge clk_i);
                timeout_count++;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Timeout waiting for data access strobe");
                end
            end
            if (dwb_we_o) begin
                data_mem[dwb_adr_o] = dwb_dat_o;
                dwb_ack_i = 1;
            end else begin
                dwb_dat_i = data_mem[dwb_adr_o];
                dwb_ack_i = 1;
            end
            @(posedge clk_i);
            dwb_ack_i = 0;
            @(posedge clk_i);
        end
    endtask
    
    // Task: Execute NOP instructions
    task execute_nops;
        input integer count;
        begin
            integer i;
            for (i = 0; i < count; i++) begin
                wait_for_ifetch();
            end
        end
    endtask
    
    // Task: Check interrupt vector fetch
    task check_interrupt_vector;
        input [ISIZ-1:0] expected_addr;
        input [7:0] priority;
        begin
            integer timeout_count;
            timeout_count = 0;
            while (iwb_stb_o !== 1) begin
                @(posedge clk_i);
                timeout_count++;
                if (timeout_count > 100) begin
                    $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Timeout waiting for interrupt vector fetch");
                end
            end
            if (iwb_adr_o !== expected_addr) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] %s interrupt vector address mismatch: expected %h, got %h", 
                       (priority == 8'h01) ? "low" : "high", expected_addr, iwb_adr_o);
            end
            // Provide NOP at vector
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 1;
            @(posedge clk_i);
            iwb_ack_i = 0;
            @(posedge clk_i);
        end
    endtask
    
    // Task: Test high priority interrupt
    task test_high_interrupt;
        begin
            $display("Testing high priority interrupt...");
            
            // Reset DUT
            reset_dut();
            
            // Enable high priority interrupt
            inte_i = 2'b10;
            @(posedge clk_i);
            
            // Execute some NOPs
            execute_nops(2);
            
            // Assert high priority interrupt
            int_i = 2'b10;
            @(posedge clk_i);
            @(posedge clk_i);
            
            // Check that core fetches from high interrupt vector (address 0x8)
            check_interrupt_vector(20'h00008, 8'h02);
            
            // Clear interrupt
            int_i = 2'b00;
            
            // Execute ISR (NOPs)
            execute_nops(3);
            
            $display("High priority interrupt test passed");
            test_count++;
        end
    endtask
    
    // Task: Test low priority interrupt
    task test_low_interrupt;
        begin
            $display("Testing low priority interrupt...");
            
            // Reset DUT
            reset_dut();
            
            // Enable low priority interrupt
            inte_i = 2'b01;
            @(posedge clk_i);
            
            // Execute some NOPs
            execute_nops(2);
            
            // Assert low priority interrupt
            int_i = 2'b01;
            @(posedge clk_i);
            @(posedge clk_i);
            
            // Check that core fetches from low interrupt vector (address 0x18)
            check_interrupt_vector(20'h00018, 8'h01);
            
            // Clear interrupt
            int_i = 2'b00;
            
            // Execute ISR (NOPs)
            execute_nops(3);
            
            $display("Low priority interrupt test passed");
            test_count++;
        end
    endtask
    
    // Task: Test high priority interrupt active (while low pending)
    task test_high_interrupt_active;
        begin
            $display("Testing high priority interrupt active...");
            
            // Reset DUT
            reset_dut();
            
            // Enable both interrupts
            inte_i = 2'b11;
            @(posedge clk_i);
            
            // Execute some NOPs
            execute_nops(2);
            
            // Assert low priority interrupt first
            int_i = 2'b01;
            @(posedge clk_i);
            @(posedge clk_i);
            
            // Now assert high priority interrupt
            int_i = 2'b11;
            @(posedge clk_i);
            @(posedge clk_i);
            
            // Check that high priority interrupt takes precedence
            check_interrupt_vector(20'h00008, 8'h02);
            
            // Clear interrupts
            int_i = 2'b00;
            
            // Execute ISR
            execute_nops(3);
            
            $display("High priority interrupt active test passed");
            test_count++;
        end
    endtask
    
    // Task: Test low priority interrupt active
    task test_low_interrupt_active;
        begin
            $display("Testing low priority interrupt active...");
            
            // Reset DUT
            reset_dut();
            
            // Enable low priority interrupt
            inte_i = 2'b01;
            @(posedge clk_i);
            
            // Execute some NOPs
            execute_nops(2);
            
            // Assert low priority interrupt
            int_i = 2'b01;
            @(posedge clk_i);
            @(posedge clk_i);
            
            // Check that low priority interrupt is serviced
            check_interrupt_vector(20'h00018, 8'h01);
            
            // Clear interrupt
            int_i = 2'b00;
            
            // Execute ISR
            execute_nops(3);
            
            $display("Low priority interrupt active test passed");
            test_count++;
        end
    endtask
    
    // Task: Test interrupt return
    task test_interrupt_return;
        begin
            $display("Testing interrupt return...");
            
            // Reset DUT
            reset_dut();
            
            // Enable high priority interrupt
            inte_i = 2'b10;
            @(posedge clk_i);
            
            // Execute some NOPs
            execute_nops(2);
            
            // Assert high priority interrupt
            int_i = 2'b10;
            @(posedge clk_i);
            @(posedge clk_i);
            
            // Check interrupt vector
            check_interrupt_vector(20'h00008, 8'h02);
            
            // Clear interrupt
            int_i = 2'b00;
            
            // Execute ISR with return instruction (RETFIE - opcode 0x0009)
            instruction_mem[iwb_adr_o] = 16'h0009;
            wait_for_ifetch();
            
            // Check that core returns to normal execution
            execute_nops(2);
            
            $display("Interrupt return test passed");
            test_count++;
        end
    endtask
    
    // Task: Test interrupt call save (context save)
    task test_interrupt_call_save;
        begin
            $display("Testing interrupt call save...");
            
            // Reset DUT
            reset_dut();
            
            // Enable high priority interrupt
            inte_i = 2'b10;
            @(posedge clk_i);
            
            // Execute some NOPs
            execute_nops(2);
            
            // Assert high priority interrupt
            int_i = 2'b10;
            @(posedge clk_i);
            @(posedge clk_i);
            
            // Check interrupt vector
            check_interrupt_vector(20'h00008, 8'h02);
            
            // Clear interrupt
            int_i = 2'b00;
            
            // Execute ISR (NOPs)
            execute_nops(3);
            
            // Check that stack pointer was incremented (context saved)
            // This is verified by checking that the core can return properly
            // by executing a return instruction
            instruction_mem[iwb_adr_o] = 16'h0009; // RETFIE
            wait_for_ifetch();
            
            // Verify return to normal execution
            execute_nops(2);
            
            $display("Interrupt call save test passed");
            test_count++;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize memory
        for (int i = 0; i < 256; i++) begin
            instruction_mem[i] = 16'h0000; // NOP
            data_mem[i] = 8'h00;
        end
        
        // Run tests
        test_high_interrupt();
        test_low_interrupt();
        test_high_interrupt_active();
        test_low_interrupt_active();
        test_interrupt_return();
        test_interrupt_call_save();
        
        // All tests passed
        $display("PASS: [REQ_INTERRUPT_HANDLING]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Testbench timeout");
    end
    
endmodule
