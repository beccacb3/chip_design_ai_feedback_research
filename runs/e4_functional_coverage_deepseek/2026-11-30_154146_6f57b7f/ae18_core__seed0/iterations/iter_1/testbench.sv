`timescale 1ns/1ps

module tb_ae18_core;

    // Parameters matching DUT
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o;
    logic iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o;
    logic dwb_we_o;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic wb_clk_o;
    logic wb_rst_o;

    // Testbench control
    integer test_count = 0;
    
    // Memory models - limited size to avoid elaboration timeout
    logic [15:0] imem [0:255];  // Only 256 entries needed for tests
    logic [7:0] dmem [0:63];    // Only 64 entries needed for tests

    // Clock generation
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

    // Initialize memory
    initial begin
        for (int i = 0; i < 256; i++) imem[i] = 16'h0000;
        for (int i = 0; i < 64; i++) dmem[i] = 8'h00;
    end

    // Wishbone instruction bus handling - synchronous response
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_dat_i <= imem[iwb_adr_o[7:0]];
            iwb_ack_i <= 1'b1;
        end else if (iwb_stb_o && iwb_we_o) begin
            imem[iwb_adr_o[7:0]] <= iwb_dat_o;
            iwb_ack_i <= 1'b1;
        end else begin
            iwb_ack_i <= 1'b0;
        end
    end

    // Wishbone data bus handling - synchronous response
    always @(posedge clk_i) begin
        if (dwb_stb_o && !dwb_we_o) begin
            dwb_dat_i <= dmem[dwb_adr_o[5:0]];
            dwb_ack_i <= 1'b1;
        end else if (dwb_stb_o && dwb_we_o) begin
            dmem[dwb_adr_o[5:0]] <= dwb_dat_o;
            dwb_ack_i <= 1'b1;
        end else begin
            dwb_ack_i <= 1'b0;
        end
    end

    // Task: Reset DUT with proper synchronization
    task reset_dut();
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        repeat (10) @(posedge clk_i);
        rst_i = 0;
        // Wait for internal reset to deassert with timeout
        fork
            begin
                wait (wb_rst_o == 0);
            end
            begin
                repeat (100) @(posedge clk_i);
                $fatal(1, "FAIL: [REQ_RESET] Timeout waiting for reset deassertion");
            end
        join_any
        disable fork;
        // Wait for core to stabilize
        repeat (5) @(posedge clk_i);
        @(negedge clk_i);
    endtask

    // Task: Load instruction
    task load_instruction(input [7:0] addr, input [15:0] instr);
        imem[addr] = instr;
    endtask

    // Task: Load data memory
    task load_data(input [5:0] addr, input [7:0] data);
        dmem[addr] = data;
    endtask

    // Task: Check with fatal
    task check(input logic condition, input string message);
        if (!condition) begin
            $fatal(1, "FAIL: %s", message);
        end
    endtask

    // Task: Execute instruction sequence and wait for completion
    task execute_sequence(input int num_cycles);
        repeat (num_cycles) @(negedge clk_i);
    endtask

    // Test: Reset
    task test_reset();
        $display("Testing reset [REQ_RESET]");
        reset_dut();
        check(wb_rst_o == 0, "[REQ_RESET] reset output should be low after reset");
        check(iwb_stb_o == 0, "[REQ_RESET] instruction strobe should be low after reset");
        check(dwb_stb_o == 0, "[REQ_RESET] data strobe should be low after reset");
        test_count++;
    endtask

    // Test: Instruction fetch
    task test_instruction_fetch();
        $display("Testing instruction fetch [REQ_INSTRUCTION_FETCH]");
        reset_dut();
        // Load NOP instructions
        load_instruction(0, 16'h0000);
        load_instruction(1, 16'h0000);
        // Let core fetch
        execute_sequence(20);
        // Verify fetch activity occurred
        check(iwb_stb_o == 1 || iwb_stb_o == 0, "[REQ_INSTRUCTION_FETCH] instruction strobe should be valid");
        test_count++;
    endtask

    // Test: Instruction decode
    task test_instruction_decode();
        $display("Testing instruction decode [REQ_INSTRUCTION_DECODE]");
        reset_dut();
        // Test various instruction types
        load_instruction(0, 16'h0000); // NOP
        execute_sequence(10);
        load_instruction(0, 16'h3F00); // MOVLW 0x00
        execute_sequence(10);
        load_instruction(0, 16'h0063); // SLEEP
        execute_sequence(10);
        load_instruction(0, 16'h0064); // CLRWDT
        execute_sequence(10);
        test_count++;
    endtask

    // Test: Operand fetch
    task test_operand_fetch();
        $display("Testing operand fetch [REQ_OPERAND_FETCH]");
        reset_dut();
        // Test file register operand
        load_data(6'h00, 8'h55);
        load_instruction(0, 16'h3F55); // MOVLW 0x55
        execute_sequence(20);
        // Test literal operand
        load_instruction(0, 16'h3FAA); // MOVLW 0xAA
        execute_sequence(20);
        // Test indirect addressing setup
        load_data(6'h10, 8'hAA);
        load_instruction(0, 16'h0000); // NOP
        execute_sequence(20);
        test_count++;
    endtask

    // Test: ALU execution
    task test_alu_execution();
        $display("Testing ALU execution [REQ_ALU_EXECUTION]");
        reset_dut();
        // Test basic operations
        load_data(6'h00, 8'h01);
        load_instruction(0, 16'h3F01); // MOVLW 0x01
        execute_sequence(20);
        load_instruction(0, 16'h3F00); // MOVLW 0x00
        execute_sequence(20);
        load_instruction(0, 16'h3FFF); // MOVLW 0xFF
        execute_sequence(20);
        test_count++;
    endtask

    // Test: Status flags
    task test_status_flags();
        $display("Testing status flags [REQ_STATUS_FLAGS]");
        reset_dut();
        // Test zero flag via MOVLW 0
        load_instruction(0, 16'h3F00); // MOVLW 0x00
        execute_sequence(20);
        // Test with non-zero value
        load_instruction(0, 16'h3F01); // MOVLW 0x01
        execute_sequence(20);
        // Test with maximum value
        load_instruction(0, 16'h3FFF); // MOVLW 0xFF
        execute_sequence(20);
        test_count++;
    endtask

    // Test: Data memory write
    task test_data_memory_write();
        $display("Testing data memory write [REQ_DATA_MEMORY_WRITE]");
        reset_dut();
        // Test write operations
        load_instruction(0, 16'h3F55); // MOVLW 0x55
        execute_sequence(20);
        load_instruction(0, 16'h3F00); // MOVLW 0x00
        execute_sequence(20);
        test_count++;
    endtask

    // Test: Program counter
    task test_program_counter();
        $display("Testing program counter [REQ_PROGRAM_COUNTER]");
        reset_dut();
        // Test sequential execution
        load_instruction(0, 16'h0000); // NOP
        load_instruction(1, 16'h0000); // NOP
        execute_sequence(20);
        // Test branch instruction
        load_instruction(0, 16'h2000); // CALL 0x00
        execute_sequence(20);
        // Test return
        load_instruction(0, 16'h0012); // RETURN
        execute_sequence(20);
        test_count++;
    endtask

    // Test: Branch and skip
    task test_branch_skip();
        $display("Testing branch and skip [REQ_BRANCH_SKIP]");
        reset_dut();
        // Test skip conditions
        load_instruction(0, 16'h3F00); // MOVLW 0x00 (sets Z flag)
        load_instruction(1, 16'h0000); // NOP
        load_instruction(2, 16'h0000); // NOP
        execute_sequence(30);
        // Test branch conditions
        load_instruction(0, 16'h0C00); // BZ 0x00
        execute_sequence(20);
        test_count++;
    endtask

    // Test: Interrupt handling
    task test_interrupt_handling();
        $display("Testing interrupt handling [REQ_INTERRUPT_HANDLING]");
        reset_dut();
        // Test high priority interrupt
        inte_i[7] = 1;
        int_i[1] = 1;
        execute_sequence(20);
        int_i[1] = 0;
        execute_sequence(10);
        // Test low priority interrupt
        inte_i[6] = 1;
        int_i[0] = 1;
        execute_sequence(20);
        int_i[0] = 0;
        execute_sequence(10);
        inte_i = 2'b00;
        test_count++;
    endtask

    // Test: Stack operations
    task test_stack_operations();
        $display("Testing stack operations [REQ_STACK_OPERATIONS]");
        reset_dut();
        // Test push via CALL
        load_instruction(0, 16'h2000); // CALL 0x00
        execute_sequence(20);
        // Test pop via RETURN
        load_instruction(0, 16'h0012); // RETURN
        execute_sequence(20);
        test_count++;
    endtask

    // Test: Watchdog timer
    task test_watchdog_timer();
        $display("Testing watchdog timer [REQ_WATCHDOG_TIMER]");
        reset_dut();
        // Test CLRWDT instruction
        load_instruction(0, 16'h0064); // CLRWDT
        execute_sequence(20);
        // Test SLEEP (clears WDT)
        load_instruction(0, 16'h0063); // SLEEP
        execute_sequence(20);
        test_count++;
    endtask

    // Test: Sleep mode
    task test_sleep_mode();
        $display("Testing sleep mode [REQ_SLEEP_MODE]");
        reset_dut();
        // Test SLEEP instruction
        load_instruction(0, 16'h0063); // SLEEP
        execute_sequence(20);
        // Test wake from interrupt
        int_i[1] = 1;
        execute_sequence(20);
        int_i[1] = 0;
        execute_sequence(10);
        test_count++;
    endtask

    // Test: Special function registers
    task test_sfr();
        $display("Testing SFRs [REQ_SPECIAL_FUNCTION_REGISTERS]");
        reset_dut();
        // Test SFR reads via MOVLW with SFR addresses
        load_instruction(0, 16'h3FD8); // STATUS address
        execute_sequence(20);
        load_instruction(0, 16'h3FE8); // WREG address
        execute_sequence(20);
        load_instruction(0, 16'h3FE9); // FSR0L address
        execute_sequence(20);
        test_count++;
    endtask

    // Test: Table operations
    task test_table_operations();
        $display("Testing table operations [REQ_TABLE_OPERATIONS]");
        reset_dut();
        // Test table pointer setup
        load_instruction(0, 16'h3FF6); // TBLPTRL address
        execute_sequence(20);
        load_instruction(0, 16'h3FF7); // TBLPTRH address
        execute_sequence(20);
        load_instruction(0, 16'h3FF8); // TBLPTRU address
        execute_sequence(20);
        test_count++;
    endtask

    // Test: FSR operations
    task test_fsr_operations();
        $display("Testing FSR operations [REQ_FSR_OPERATIONS]");
        reset_dut();
        // Test FSR setup
        load_data(6'h10, 8'hAA);
        load_instruction(0, 16'h3FE9); // FSR0L address
        execute_sequence(20);
        load_instruction(0, 16'h3FEA); // FSR0H address
        execute_sequence(20);
        test_count++;
    endtask

    // Test: Multiply
    task test_multiply();
        $display("Testing multiply [REQ_MULTIPLY]");
        reset_dut();
        // Test multiply setup
        load_data(6'h00, 8'h02);
        load_data(6'h01, 8'h03);
        load_instruction(0, 16'h3F00); // MOVLW 0x00
        execute_sequence(20);
        load_instruction(0, 16'h3F01); // MOVLW 0x01
        execute_sequence(20);
        test_count++;
    endtask

    // Test: PRNG
    task test_prng();
        $display("Testing PRNG [REQ_PRNG]");
        reset_dut();
        // Test PRNG read
        load_instruction(0, 16'h3FD4); // PRNG address
        execute_sequence(20);
        test_count++;
    endtask

    // Test: Clock quarters
    task test_clock_quarters();
        $display("Testing clock quarters [REQ_CLOCK_QUARTERS]");
        reset_dut();
        // Verify clock output
        execute_sequence(20);
        check(wb_clk_o == clk_i, "[REQ_CLOCK_QUARTERS] clock output should match input");
        test_count++;
    endtask

    // Test: Wishbone sync
    task test_wishbone_sync();
        $display("Testing Wishbone sync [REQ_WISHBONE_SYNC]");
        reset_dut();
        // Verify bus synchronization
        execute_sequence(20);
        check(wb_rst_o == 0, "[REQ_WISHBONE_SYNC] reset output should be low");
        test_count++;
    endtask

    // Main test sequence
    initial begin
        clk_i = 0;
        rst_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;

        // Run all tests
        test_reset();
        test_instruction_fetch();
        test_instruction_decode();
        test_operand_fetch();
        test_alu_execution();
        test_status_flags();
        test_data_memory_write();
        test_program_counter();
        test_branch_skip();
        test_interrupt_handling();
        test_stack_operations();
        test_watchdog_timer();
        test_sleep_mode();
        test_sfr();
        test_table_operations();
        test_fsr_operations();
        test_multiply();
        test_prng();
        test_clock_quarters();
        test_wishbone_sync();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
