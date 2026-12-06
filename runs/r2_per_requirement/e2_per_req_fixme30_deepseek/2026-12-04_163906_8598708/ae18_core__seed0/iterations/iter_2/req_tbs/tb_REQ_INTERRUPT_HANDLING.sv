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
    
    // Testbench control
    integer test_count = 0;
    logic [15:0] mem [0:65535]; // Instruction memory model
    logic [7:0] dmem [0:4095];  // Data memory model
    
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
    
    // Instruction memory model
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_dat_i <= mem[iwb_adr_o];
            iwb_ack_i <= 1;
        end else begin
            iwb_ack_i <= 0;
        end
    end
    
    // Data memory model
    always @(posedge clk_i) begin
        if (dwb_stb_o) begin
            if (dwb_we_o) begin
                dmem[dwb_adr_o] <= dwb_dat_o;
            end else begin
                dwb_dat_i <= dmem[dwb_adr_o];
            end
            dwb_ack_i <= 1;
        end else begin
            dwb_ack_i <= 0;
        end
    end
    
    // Task: Reset DUT
    task reset_dut;
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        repeat (4) @(posedge clk_i);
        rst_i = 0;
        @(posedge clk_i);
    endtask
    
    // Task: Load instruction memory
    task load_instruction;
        input [ISIZ-1:0] addr;
        input [15:0] data;
        mem[addr] = data;
    endtask
    
    // Task: Wait for N clock cycles
    task wait_cycles;
        input int n;
        repeat (n) @(posedge clk_i);
    endtask
    
    // Task: Check interrupt vector jump
    task check_interrupt_vector;
        input [ISIZ-1:0] expected_addr;
        input string priority;
        integer i;
        begin
            // Wait for instruction fetch to the vector address
            for (i = 0; i < 20; i++) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_we_o && iwb_adr_o == expected_addr) begin
                    $display("INFO: [REQ_INTERRUPT_HANDLING] %s interrupt vector fetched at address %h", priority, expected_addr);
                    return;
                end
            end
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] %s interrupt vector not fetched at expected address %h", priority, expected_addr);
        end
    endtask
    
    // Task: Check context save (stack push)
    task check_context_save;
        input [ISIZ-1:0] expected_pc;
        logic [7:0] tosl, tosh, tosu;
        logic [7:0] stkptr;
        logic [19:0] tos_value;
        begin
            // Read stack pointer from data memory
            stkptr = dmem[16'hFFFC];
            tosl = dmem[16'hFFFD];
            tosh = dmem[16'hFFFE];
            tosu = dmem[16'hFFFF];
            
            // Check that stack pointer is non-zero (something was pushed)
            if (stkptr == 8'h00) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Stack pointer not incremented during interrupt call");
            end
            
            // Check that TOS contains expected PC (lower 20 bits)
            tos_value = {tosu[3:0], tosh, tosl};
            if (tos_value != expected_pc[19:0]) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Stack top does not contain expected PC %h, got %h", 
                       expected_pc, tos_value);
            end
        end
    endtask
    
    // Task: Check context restore (stack pop)
    task check_context_restore;
        input [ISIZ-1:0] expected_pc;
        integer i;
        begin
            // After RETFIE, PC should be restored to expected_pc
            // We'll check that the next instruction fetch is at expected_pc
            for (i = 0; i < 20; i++) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_we_o && iwb_adr_o == expected_pc) begin
                    $display("INFO: [REQ_INTERRUPT_HANDLING] Context restored, PC back to %h", expected_pc);
                    return;
                end
            end
            $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Context not restored, PC did not return to %h", expected_pc);
        end
    endtask
    
    // Test 1: High priority interrupt pending
    task test_high_interrupt_pending;
        integer i;
        begin
            $display("INFO: [REQ_INTERRUPT_HANDLING] Starting test: high_interrupt_pending");
            
            // Reset DUT
            reset_dut();
            
            // Load a simple program: NOP instructions
            for (i = 0; i < 10; i++) begin
                load_instruction(i, 16'h0000); // NOP
            end
            
            // Enable high priority interrupt
            inte_i = 2'b10; // bit 7 = high priority enable
            
            // Assert high priority interrupt
            int_i = 2'b10;
            
            // Wait for interrupt vector fetch (high priority vector is at 0x8)
            check_interrupt_vector(20'h00008, "high");
            
            // Check context save
            check_context_save(20'h00001); // PC should be at next instruction after NOP
            
            // Clear interrupt
            int_i = 2'b00;
            
            test_count++;
            $display("INFO: [REQ_INTERRUPT_HANDLING] Test high_interrupt_pending passed");
        end
    endtask
    
    // Test 2: Low priority interrupt pending
    task test_low_interrupt_pending;
        integer i;
        begin
            $display("INFO: [REQ_INTERRUPT_HANDLING] Starting test: low_interrupt_pending");
            
            // Reset DUT
            reset_dut();
            
            // Load a simple program: NOP instructions
            for (i = 0; i < 10; i++) begin
                load_instruction(i, 16'h0000); // NOP
            end
            
            // Enable low priority interrupt
            inte_i = 2'b01; // bit 6 = low priority enable
            
            // Assert low priority interrupt
            int_i = 2'b01;
            
            // Wait for interrupt vector fetch (low priority vector is at 0x18)
            check_interrupt_vector(20'h00018, "low");
            
            // Check context save
            check_context_save(20'h00001);
            
            // Clear interrupt
            int_i = 2'b00;
            
            test_count++;
            $display("INFO: [REQ_INTERRUPT_HANDLING] Test low_interrupt_pending passed");
        end
    endtask
    
    // Test 3: High priority interrupt active
    task test_high_interrupt_active;
        begin
            $display("INFO: [REQ_INTERRUPT_HANDLING] Starting test: high_interrupt_active");
            
            // Reset DUT
            reset_dut();
            
            // Load program: NOP at 0, then RETFIE at 8 (high vector)
            load_instruction(0, 16'h0000); // NOP
            load_instruction(8, 16'h0004); // RETFIE (simplified)
            
            // Enable high priority interrupt
            inte_i = 2'b10;
            
            // Assert high priority interrupt
            int_i = 2'b10;
            
            // Wait for interrupt vector fetch
            check_interrupt_vector(20'h00008, "high");
            
            // Clear interrupt
            int_i = 2'b00;
            
            // Wait for RETFIE execution and context restore
            check_context_restore(20'h00001);
            
            test_count++;
            $display("INFO: [REQ_INTERRUPT_HANDLING] Test high_interrupt_active passed");
        end
    endtask
    
    // Test 4: Low priority interrupt active
    task test_low_interrupt_active;
        begin
            $display("INFO: [REQ_INTERRUPT_HANDLING] Starting test: low_interrupt_active");
            
            // Reset DUT
            reset_dut();
            
            // Load program: NOP at 0, then RETFIE at 0x18 (low vector)
            load_instruction(0, 16'h0000); // NOP
            load_instruction(24, 16'h0004); // RETFIE (simplified)
            
            // Enable low priority interrupt
            inte_i = 2'b01;
            
            // Assert low priority interrupt
            int_i = 2'b01;
            
            // Wait for interrupt vector fetch
            check_interrupt_vector(20'h00018, "low");
            
            // Clear interrupt
            int_i = 2'b00;
            
            // Wait for RETFIE execution and context restore
            check_context_restore(20'h00001);
            
            test_count++;
            $display("INFO: [REQ_INTERRUPT_HANDLING] Test low_interrupt_active passed");
        end
    endtask
    
    // Test 5: Interrupt return
    task test_interrupt_return;
        begin
            $display("INFO: [REQ_INTERRUPT_HANDLING] Starting test: interrupt_return");
            
            // Reset DUT
            reset_dut();
            
            // Load program: NOP at 0, RETFIE at 8 (high vector)
            load_instruction(0, 16'h0000); // NOP
            load_instruction(8, 16'h0004); // RETFIE
            
            // Enable high priority interrupt
            inte_i = 2'b10;
            
            // Assert high priority interrupt
            int_i = 2'b10;
            
            // Wait for interrupt vector fetch
            check_interrupt_vector(20'h00008, "high");
            
            // Clear interrupt
            int_i = 2'b00;
            
            // Wait for RETFIE and check return to original PC
            check_context_restore(20'h00001);
            
            // Verify stack pointer is back to 0 (popped)
            wait_cycles(2);
            if (dmem[16'hFFFC] != 8'h00) begin
                $fatal(1, "FAIL: [REQ_INTERRUPT_HANDLING] Stack pointer not restored after RETFIE");
            end
            
            test_count++;
            $display("INFO: [REQ_INTERRUPT_HANDLING] Test interrupt_return passed");
        end
    endtask
    
    // Test 6: Interrupt call save
    task test_interrupt_call_save;
        begin
            $display("INFO: [REQ_INTERRUPT_HANDLING] Starting test: interrupt_call_save");
            
            // Reset DUT
            reset_dut();
            
            // Load program: NOP at 0, NOP at 1, RETFIE at 8 (high vector)
            load_instruction(0, 16'h0000); // NOP
            load_instruction(1, 16'h0000); // NOP
            load_instruction(8, 16'h0004); // RETFIE
            
            // Enable high priority interrupt
            inte_i = 2'b10;
            
            // Assert high priority interrupt
            int_i = 2'b10;
            
            // Wait for interrupt vector fetch
            check_interrupt_vector(20'h00008, "high");
            
            // Check context save - PC should be 2 (next instruction after current)
            check_context_save(20'h00002);
            
            // Clear interrupt
            int_i = 2'b00;
            
            // Wait for RETFIE and check return
            check_context_restore(20'h00002);
            
            test_count++;
            $display("INFO: [REQ_INTERRUPT_HANDLING] Test interrupt_call_save passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize memory
        for (int i = 0; i < 65536; i++) mem[i] = 16'h0000;
        for (int i = 0; i < 4096; i++) dmem[i] = 8'h00;
        
        // Run tests
        test_high_interrupt_pending();
        test_low_interrupt_pending();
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
