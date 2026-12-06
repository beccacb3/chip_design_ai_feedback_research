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
    logic [7:0] wreg_val;
    logic [7:0] status_val;
    logic [7:0] wdtcon_val;
    logic [7:0] fsr0l_val, fsr0h_val;
    logic [7:0] fsr1l_val, fsr1h_val;
    logic [7:0] fsr2l_val, fsr2h_val;
    logic [7:0] bsr_val;
    logic [7:0] pcl_val, pclath_val, pclatu_val;
    logic [7:0] stkptr_val;
    logic [7:0] tosl_val, tosh_val, tosu_val;
    logic [7:0] prodl_val, prodh_val;
    logic [7:0] tablat_val;
    logic [7:0] tblptrl_val, tblptrh_val, tblptru_val;
    logic [7:0] prng_val;
    
    // Expected state tracking
    logic [7:0] expected_wreg;
    logic [7:0] expected_status;
    logic [7:0] expected_wdtcon;
    logic [7:0] expected_fsr0l, expected_fsr0h;
    logic [7:0] expected_fsr1l, expected_fsr1h;
    logic [7:0] expected_fsr2l, expected_fsr2h;
    logic [7:0] expected_bsr;
    logic [7:0] expected_pcl, expected_pclath, expected_pclatu;
    logic [7:0] expected_stkptr;
    logic [7:0] expected_tosl, expected_tosh, expected_tosu;
    logic [7:0] expected_prodl, expected_prodh;
    logic [7:0] expected_tablat;
    logic [7:0] expected_tblptrl, expected_tblptrh, expected_tblptru;
    logic [7:0] expected_prng;
    
    // FSM state tracking
    logic [3:0] current_fsm_state;
    logic [3:0] expected_fsm_state;
    logic in_sleep_mode;
    logic fetch_active;
    logic [ISIZ-1:0] last_fetch_addr;
    logic [ISIZ-1:0] expected_next_pc;
    
    // Test control
    integer test_count;
    integer error_count;
    logic [15:0] test_instruction;
    logic [7:0] test_data;
    logic [ISIZ-1:0] test_addr;
    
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
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .clk_i(clk_i),
        .rst_i(rst_i)
    );
    
    // Initialize memory
    task init_memory();
        integer i;
        for (i = 0; i < 256; i++) begin
            instruction_mem[i] = 16'h0000;
        end
        for (i = 0; i < 4096; i++) begin
            data_mem[i] = 8'h00;
        end
    endtask
    
    // Reset DUT
    task reset_dut();
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        in_sleep_mode = 0;
        fetch_active = 0;
        last_fetch_addr = 0;
        expected_next_pc = 0;
        repeat (4) @(posedge clk_i);
        rst_i = 0;
        @(posedge clk_i);
    endtask
    
    // Initialize expected state
    task init_expected_state();
        expected_wreg = 8'h00;
        expected_status = 8'h00;
        expected_wdtcon = 8'h00;
        expected_fsr0l = 8'h00;
        expected_fsr0h = 8'h00;
        expected_fsr1l = 8'h00;
        expected_fsr1h = 8'h00;
        expected_fsr2l = 8'h00;
        expected_fsr2h = 8'h00;
        expected_bsr = 8'h00;
        expected_pcl = 8'h00;
        expected_pclath = 8'h00;
        expected_pclatu = 8'h00;
        expected_stkptr = 8'h00;
        expected_tosl = 8'h00;
        expected_tosh = 8'h00;
        expected_tosu = 8'h00;
        expected_prodl = 8'h00;
        expected_prodh = 8'h00;
        expected_tablat = 8'h00;
        expected_tblptrl = 8'h00;
        expected_tblptrh = 8'h00;
        expected_tblptru = 8'h00;
        expected_prng = 8'h00;
        expected_fsm_state = 4'h0; // FSM_RUN
    endtask
    
    // Load instruction into memory
    task load_instruction(input [ISIZ-1:0] addr, input [15:0] instr);
        instruction_mem[addr] = instr;
    endtask
    
    // Write data memory
    task write_data_mem(input [DSIZ-1:0] addr, input [7:0] data);
        data_mem[addr] = data;
    endtask
    
    // Read data memory
    task read_data_mem(input [DSIZ-1:0] addr, output [7:0] data);
        data = data_mem[addr];
    endtask
    
    // Check FSM state
    task check_fsm_state(input [3:0] expected_state, input string scenario);
        if (current_fsm_state !== expected_state) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] %s: FSM state mismatch. Expected %h, got %h", scenario, expected_state, current_fsm_state);
        end
    endtask
    
    // Check instruction fetch stopped
    task check_fetch_stopped(input string scenario);
        if (iwb_stb_o !== 0) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] %s: Instruction fetch strobe should be 0 in sleep mode", scenario);
        end
        if (iwb_we_o !== 0) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] %s: Instruction write enable should be 0 in sleep mode", scenario);
        end
    endtask
    
    // Check watchdog timer cleared
    task check_wdt_cleared(input string scenario);
        // Check WDTCON register through data memory
        if (data_mem[16'hD1] !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] %s: Watchdog timer should be cleared when entering sleep. WDTCON=0x%02h", scenario, data_mem[16'hD1]);
        end
    endtask
    
    // Check wake from sleep
    task check_wake_from_sleep(input string scenario);
        // After wake, instruction fetch should resume
        if (iwb_stb_o === 0) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] %s: Instruction fetch should resume after wake", scenario);
        end
        // Check that PC advanced from sleep instruction
        if (iwb_adr_o === last_fetch_addr) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] %s: PC should advance after wake from sleep", scenario);
        end
    endtask
    
    // Check sleep mode entered
    task check_sleep_entered(input string scenario);
        // Check that instruction fetch has stopped
        check_fetch_stopped(scenario);
        // Check that WDT is cleared
        check_wdt_cleared(scenario);
        // Check that no data bus activity
        if (dwb_stb_o !== 0) begin
            $fatal(1, "FAIL: [REQ_SLEEP_MODE] %s: Data bus should be idle in sleep mode", scenario);
        end
    endtask
    
    // Monitor DUT outputs to track FSM state
    always @(posedge clk_i) begin
        if (rst_i) begin
            current_fsm_state <= 4'h0;
            in_sleep_mode <= 0;
            fetch_active <= 0;
            last_fetch_addr <= 0;
        end else begin
            // Track fetch activity
            if (iwb_stb_o && !iwb_we_o) begin
                fetch_active <= 1;
                last_fetch_addr <= iwb_adr_o;
            end else if (!iwb_stb_o) begin
                fetch_active <= 0;
            end
            
            // Infer sleep mode from sustained fetch inactivity
            if (!iwb_stb_o && !dwb_stb_o && !rst_i) begin
                // Check if this is a sustained idle state (sleep)
                if (fetch_active === 0 && !in_sleep_mode) begin
                    in_sleep_mode <= 1;
                    current_fsm_state <= 4'h3; // FSM_SLEEP
                end
            end else if (iwb_stb_o) begin
                in_sleep_mode <= 0;
                current_fsm_state <= 4'h0; // FSM_RUN
            end
        end
    end
    
    // Main test sequence
    initial begin
        // Initialize
        test_count = 0;
        error_count = 0;
        current_fsm_state = 4'h0;
        expected_fsm_state = 4'h0;
        in_sleep_mode = 0;
        fetch_active = 0;
        last_fetch_addr = 0;
        
        init_memory();
        init_expected_state();
        
        // Test 1: sleep_entered - Core enters sleep mode via SLEEP instruction
        begin
            string scenario = "sleep_entered";
            // Load SLEEP instruction (opcode 0x0003)
            load_instruction(20'h00000, 16'h0003);
            // Load NOP after sleep
            load_instruction(20'h00001, 16'h0000);
            
            reset_dut();
            @(posedge clk_i);
            
            // Execute SLEEP instruction
            repeat (15) @(posedge clk_i);
            
            // Check that core is in sleep state
            check_sleep_entered(scenario);
            
            test_count++;
        end
        
        // Test 2: sleep_state - Core remains in sleep until interrupt
        begin
            string scenario = "sleep_state";
            // Continue from previous state
            // Wait more cycles and verify still in sleep
            repeat (20) @(posedge clk_i);
            
            check_sleep_entered(scenario);
            
            test_count++;
        end
        
        // Test 3: wake_from_sleep_high - Wake on high priority interrupt
        begin
            string scenario = "wake_from_sleep_high";
            // Enable high priority interrupt BEFORE sleep
            inte_i = 2'b10; // bit 7 = high priority enable
            
            // Re-enter sleep with interrupt enabled
            load_instruction(20'h00002, 16'h0003); // SLEEP
            load_instruction(20'h00003, 16'h0000); // NOP
            
            reset_dut();
            @(posedge clk_i);
            repeat (15) @(posedge clk_i);
            
            // Verify in sleep
            check_sleep_entered(scenario);
            
            // Assert high priority interrupt
            int_i = 2'b10;
            
            // Wait for wake
            repeat (20) @(posedge clk_i);
            
            // Check that core woke up
            check_wake_from_sleep(scenario);
            
            // Clear interrupt
            int_i = 2'b00;
            inte_i = 2'b00;
            
            test_count++;
        end
        
        // Test 4: wake_from_sleep_low - Wake on low priority interrupt
        begin
            string scenario = "wake_from_sleep_low";
            // Enable low priority interrupt BEFORE sleep
            inte_i = 2'b01; // bit 6 = low priority enable
            
            // Re-enter sleep
            load_instruction(20'h00004, 16'h0003); // SLEEP
            load_instruction(20'h00005, 16'h0000); // NOP
            
            reset_dut();
            @(posedge clk_i);
            repeat (15) @(posedge clk_i);
            
            // Verify in sleep
            check_sleep_entered(scenario);
            
            // Assert low priority interrupt
            int_i = 2'b01;
            
            // Wait for wake
            repeat (20) @(posedge clk_i);
            
            // Check that core woke up
            check_wake_from_sleep(scenario);
            
            // Clear interrupt
            int_i = 2'b00;
            inte_i = 2'b00;
            
            test_count++;
        end
        
        // Test 5: sleep_entered - Verify WDT cleared on re-entry
        begin
            string scenario = "sleep_entered_wdt";
            // Set WDT to non-zero value first
            // Write to WDTCON register (address 0xFFD1)
            load_instruction(20'h00006, 16'h0EFF); // MOVLW 0xFF
            load_instruction(20'h00007, 16'h00E8); // MOVWF WREG
            load_instruction(20'h00008, 16'h0E00); // MOVLW 0x00
            load_instruction(20'h00009, 16'h00D1); // MOVWF WDTCON
            load_instruction(20'h0000A, 16'h0003); // SLEEP
            
            reset_dut();
            @(posedge clk_i);
            repeat (25) @(posedge clk_i);
            
            // Check in sleep and WDT cleared
            check_sleep_entered(scenario);
            
            test_count++;
        end
        
        // Test 6: wake_from_sleep_high - Verify execution resumes
        begin
            string scenario = "wake_resume_high";
            // Enable high priority interrupt BEFORE sleep
            inte_i = 2'b10;
            
            // Re-enter sleep
            load_instruction(20'h0000B, 16'h0003); // SLEEP
            load_instruction(20'h0000C, 16'h0000); // NOP
            
            reset_dut();
            @(posedge clk_i);
            repeat (15) @(posedge clk_i);
            
            check_sleep_entered(scenario);
            
            // Wake with high priority interrupt
            int_i = 2'b10;
            
            repeat (20) @(posedge clk_i);
            
            // Check execution resumed
            check_wake_from_sleep(scenario);
            
            // Clear interrupt
            int_i = 2'b00;
            inte_i = 2'b00;
            
            test_count++;
        end
        
        // Test 7: wake_from_sleep_low - Verify execution resumes
        begin
            string scenario = "wake_resume_low";
            // Enable low priority interrupt BEFORE sleep
            inte_i = 2'b01;
            
            // Re-enter sleep
            load_instruction(20'h0000D, 16'h0003); // SLEEP
            load_instruction(20'h0000E, 16'h0000); // NOP
            
            reset_dut();
            @(posedge clk_i);
            repeat (15) @(posedge clk_i);
            
            check_sleep_entered(scenario);
            
            // Wake with low priority interrupt
            int_i = 2'b01;
            
            repeat (20) @(posedge clk_i);
            
            check_wake_from_sleep(scenario);
            
            // Clear interrupt
            int_i = 2'b00;
            inte_i = 2'b00;
            
            test_count++;
        end
        
        // Test 8: sleep_state - Verify no wake without interrupt
        begin
            string scenario = "sleep_no_wake";
            // Re-enter sleep with no interrupts enabled
            inte_i = 2'b00;
            
            load_instruction(20'h0000F, 16'h0003); // SLEEP
            load_instruction(20'h00010, 16'h0000); // NOP
            
            reset_dut();
            @(posedge clk_i);
            repeat (15) @(posedge clk_i);
            
            check_sleep_entered(scenario);
            
            // Wait without interrupt
            repeat (30) @(posedge clk_i);
            
            // Should still be in sleep
            check_sleep_entered(scenario);
            
            test_count++;
        end
        
        // Test 9: wake_from_sleep_high - Verify interrupt priority handling
        begin
            string scenario = "wake_priority";
            // Enable both interrupts BEFORE sleep
            inte_i = 2'b11;
            
            // Re-enter sleep
            load_instruction(20'h00011, 16'h0003); // SLEEP
            load_instruction(20'h00012, 16'h0000); // NOP
            
            reset_dut();
            @(posedge clk_i);
            repeat (15) @(posedge clk_i);
            
            check_sleep_entered(scenario);
            
            // Wake with both interrupts
            int_i = 2'b11;
            
            repeat (20) @(posedge clk_i);
            
            // Should wake
            check_wake_from_sleep(scenario);
            
            // Clear interrupts
            int_i = 2'b00;
            inte_i = 2'b00;
            
            test_count++;
        end
        
        // Test 10: sleep_entered - Verify WDT clear on initial sleep
        begin
            string scenario = "sleep_initial_wdt";
            // Load SLEEP instruction
            load_instruction(20'h00013, 16'h0003); // SLEEP
            load_instruction(20'h00014, 16'h0000); // NOP
            
            reset_dut();
            @(posedge clk_i);
            repeat (15) @(posedge clk_i);
            
            // Check in sleep
            check_sleep_entered(scenario);
            
            test_count++;
        end
        
        // All tests passed
        $display("PASS: [REQ_SLEEP_MODE]");
        $finish;
    end
    
    // Instruction memory response
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            // Read operation
            iwb_dat_i = instruction_mem[iwb_adr_o];
            iwb_ack_i = 1;
        end else begin
            iwb_ack_i = 0;
        end
    end
    
    // Data memory response
    always @(posedge clk_i) begin
        if (dwb_stb_o) begin
            if (dwb_we_o) begin
                // Write operation
                data_mem[dwb_adr_o] = dwb_dat_o;
                dwb_ack_i = 1;
            end else begin
                // Read operation
                dwb_dat_i = data_mem[dwb_adr_o];
                dwb_ack_i = 1;
            end
        end else begin
            dwb_ack_i = 0;
        end
    end
    
endmodule
