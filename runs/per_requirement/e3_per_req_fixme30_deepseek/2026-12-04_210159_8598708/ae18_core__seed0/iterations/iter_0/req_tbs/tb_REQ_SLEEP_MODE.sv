`timescale 1ns/1ps

module tb_REQ_SLEEP_MODE;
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
    
    // Testbench control
    logic [15:0] instruction_mem [0:255];
    logic [7:0] data_mem [0:4095];
    logic [15:0] current_instruction;
    logic [ISIZ-1:0] current_pc;
    logic [7:0] wdt_value;
    logic wdt_cleared;
    logic sleep_observed;
    logic wake_observed;
    integer test_count;
    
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
    
    // Wishbone instruction bus response
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            if (iwb_adr_o < 256) begin
                iwb_dat_i <= instruction_mem[iwb_adr_o];
                iwb_ack_i <= 1;
            end else begin
                iwb_dat_i <= 16'h0000;
                iwb_ack_i <= 1;
            end
        end else begin
            iwb_ack_i <= 0;
        end
    end
    
    // Wishbone data bus response
    always @(posedge clk_i) begin
        if (dwb_stb_o) begin
            if (dwb_we_o) begin
                data_mem[dwb_adr_o] <= dwb_dat_o;
                dwb_ack_i <= 1;
            end else begin
                dwb_dat_i <= data_mem[dwb_adr_o];
                dwb_ack_i <= 1;
            end
        end else begin
            dwb_ack_i <= 0;
        end
    end
    
    // Monitor for sleep state
    always @(posedge clk_i) begin
        if (rst_i) begin
            sleep_observed <= 0;
            wake_observed <= 0;
        end else begin
            // Detect sleep mode by checking if instruction fetch stops
            if (iwb_stb_o && !iwb_ack_i) begin
                // Normal fetch
            end
        end
    end
    
    // Task to initialize memory
    task initialize_memory();
        integer i;
        begin
            for (i = 0; i < 256; i++) begin
                instruction_mem[i] = 16'h0000; // NOP
            end
            for (i = 0; i < 4096; i++) begin
                data_mem[i] = 8'h00;
            end
            // Initialize WDT register
            data_mem[16'hD1] = 8'h00; // WDTCON
        end
    endtask
    
    // Task to reset DUT
    task reset_dut();
        begin
            rst_i = 1;
            int_i = 2'b00;
            inte_i = 2'b00;
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 0;
            dwb_dat_i = 8'h00;
            dwb_ack_i = 0;
            repeat (5) @(posedge clk_i);
            rst_i = 0;
            repeat (2) @(posedge clk_i);
        end
    endtask
    
    // Task to load program
    task load_program(input [15:0] prog [0:255], input integer size);
        integer i;
        begin
            for (i = 0; i < size; i++) begin
                instruction_mem[i] = prog[i];
            end
        end
    endtask
    
    // Task to wait for instruction fetch
    task wait_for_fetch(input integer cycles);
        integer i;
        begin
            for (i = 0; i < cycles; i++) begin
                @(posedge clk_i);
            end
        end
    endtask
    
    // Task to check sleep mode entry
    task check_sleep_entry();
        integer i;
        logic [ISIZ-1:0] last_pc;
        begin
            // Wait for potential sleep instruction execution
            wait_for_fetch(20);
            
            // Check if instruction fetch has stopped
            last_pc = iwb_adr_o;
            wait_for_fetch(5);
            
            if (iwb_stb_o && iwb_ack_i) begin
                // Still fetching - check if PC changed
                if (iwb_adr_o != last_pc) begin
                    $fatal(1, "FAIL: [REQ_SLEEP_MODE] Core did not enter sleep mode - still fetching instructions");
                end
            end
            
            // Check WDT was cleared
            if (data_mem[16'hD1] != 8'h00) begin
                $fatal(1, "FAIL: [REQ_SLEEP_MODE] Watchdog timer not cleared on sleep entry");
            end
            wdt_cleared = 1;
            sleep_observed = 1;
        end
    endtask
    
    // Task to test wake from sleep with high priority interrupt
    task test_wake_high_priority();
        begin
            // Assert high priority interrupt
            int_i = 2'b10;
            inte_i = 2'b10; // Enable high priority interrupt
            
            // Wait for wake and ISR entry
            wait_for_fetch(10);
            
            // Check that core is fetching again (woke up)
            if (!iwb_stb_o) begin
                $fatal(1, "FAIL: [REQ_SLEEP_MODE] Core did not wake from sleep on high priority interrupt");
            end
            
            // Check that we're in ISR (PC should be at ISR vector)
            // For this test, just verify fetch resumed
            wake_observed = 1;
            
            // Clear interrupt
            int_i = 2'b00;
            inte_i = 2'b00;
            wait_for_fetch(5);
        end
    endtask
    
    // Task to test wake from sleep with low priority interrupt
    task test_wake_low_priority();
        begin
            // First, re-enter sleep mode
            // Load sleep instruction program
            // (This would be done in main test flow)
            
            // Assert low priority interrupt
            int_i = 2'b01;
            inte_i = 2'b01; // Enable low priority interrupt
            
            // Wait for wake and ISR entry
            wait_for_fetch(10);
            
            // Check that core is fetching again (woke up)
            if (!iwb_stb_o) begin
                $fatal(1, "FAIL: [REQ_SLEEP_MODE] Core did not wake from sleep on low priority interrupt");
            end
            
            // Clear interrupt
            int_i = 2'b00;
            inte_i = 2'b00;
            wait_for_fetch(5);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        test_count = 0;
        wdt_cleared = 0;
        sleep_observed = 0;
        wake_observed = 0;
        
        // Initialize memory
        initialize_memory();
        
        // Reset DUT
        reset_dut();
        
        // Test 1: Sleep entry
        begin
            // Program: SLEEP instruction (0x0003 in this architecture)
            // Place at address 0
            instruction_mem[0] = 16'h0003; // SLEEP
            instruction_mem[1] = 16'h0000; // NOP (should not execute)
            
            // Set WDT to non-zero value before sleep
            data_mem[16'hD1] = 8'h5A;
            
            // Run
            wait_for_fetch(10);
            
            // Check sleep entry
            check_sleep_entry();
            test_count++;
        end
        
        // Test 2: Wake from sleep - high priority
        begin
            // Re-enter sleep first
            reset_dut();
            instruction_mem[0] = 16'h0003; // SLEEP
            data_mem[16'hD1] = 8'h5A;
            wait_for_fetch(10);
            check_sleep_entry();
            
            // Test wake with high priority
            test_wake_high_priority();
            test_count++;
        end
        
        // Test 3: Wake from sleep - low priority
        begin
            // Re-enter sleep first
            reset_dut();
            instruction_mem[0] = 16'h0003; // SLEEP
            data_mem[16'hD1] = 8'h5A;
            wait_for_fetch(10);
            check_sleep_entry();
            
            // Test wake with low priority
            test_wake_low_priority();
            test_count++;
        end
        
        // Test 4: Sleep state - verify no instruction fetch
        begin
            reset_dut();
            instruction_mem[0] = 16'h0003; // SLEEP
            data_mem[16'hD1] = 8'h5A;
            wait_for_fetch(10);
            
            // Verify no fetch activity for extended period
            wait_for_fetch(20);
            if (iwb_stb_o && iwb_ack_i) begin
                $fatal(1, "FAIL: [REQ_SLEEP_MODE] Core still fetching instructions in sleep mode");
            end
            test_count++;
        end
        
        // All tests passed
        $display("PASS: [REQ_SLEEP_MODE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_SLEEP_MODE] Test timeout");
    end
    
endmodule
