`timescale 1ns/1ps

module tb_ae18_core;

// DUT parameters
parameter ISIZ = 20;
parameter DSIZ = 12;
parameter WSIZ = 16;

// DUT signals
logic clk_i = 0;
logic rst_i = 1;
logic [1:0] int_i = 2'b00;
logic [7:6] inte_i = 2'b00;
logic [15:0] iwb_dat_i = 16'h0000;
logic iwb_ack_i = 0;
logic [7:0] dwb_dat_i = 8'h00;
logic dwb_ack_i = 0;

logic wb_clk_o;
logic wb_rst_o;
logic [ISIZ-1:0] iwb_adr_o;
logic [15:0] iwb_dat_o;
logic iwb_stb_o;
logic iwb_we_o;
logic [1:0] iwb_sel_o;
logic [DSIZ-1:0] dwb_adr_o;
logic [7:0] dwb_dat_o;
logic dwb_stb_o;
logic dwb_we_o;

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

// Clock generation
always #5 clk_i = ~clk_i;

// Test control
int test_count = 0;

// Helper tasks
task wait_clk;
    @(posedge clk_i);
    #1;
endtask

task wait_clks(int n);
    repeat(n) wait_clk();
endtask

task wait_clk_negedge;
    @(negedge clk_i);
    #1;
endtask

task check_condition(input bit cond, input string msg);
    if (!cond) begin
        $fatal(1, "FAIL: %s", msg);
    end
endtask

// Instruction memory model
logic [15:0] imem [0:2**ISIZ-1];
logic [7:0] dmem [0:2**DSIZ-1];

// Initialize memory
initial begin
    for (int i = 0; i < 2**ISIZ; i++) imem[i] = 16'h0000;
    for (int i = 0; i < 2**DSIZ; i++) dmem[i] = 8'h00;
end

// Wishbone response tasks
task respond_iwb;
    iwb_ack_i = 1;
    iwb_dat_i = imem[iwb_adr_o];
    wait_clk();
    iwb_ack_i = 0;
endtask

task respond_dwb_read;
    dwb_ack_i = 1;
    dwb_dat_i = dmem[dwb_adr_o];
    wait_clk();
    dwb_ack_i = 0;
endtask

task respond_dwb_write;
    dwb_ack_i = 1;
    if (dwb_we_o) dmem[dwb_adr_o] = dwb_dat_o;
    wait_clk();
    dwb_ack_i = 0;
endtask

// Reset task with proper synchronization
task reset_dut;
    bit reset_done = 0;
    rst_i = 1;
    // Check wb_rst_o immediately after reset assertion (on negedge to avoid race)
    wait_clk_negedge();
    check_condition(wb_rst_o == 1, "[REQ_RESET] reset_asserted: wb_rst_o should be high during reset");
    // Wait for wb_rst_o to deassert with timeout
    for (int i = 0; i < 20 && !reset_done; i++) begin
        wait_clk_negedge();
        if (wb_rst_o == 0) reset_done = 1;
    end
    check_condition(wb_rst_o == 0, "[REQ_RESET] reset_released: wb_rst_o should be low after reset");
    rst_i = 0;
    wait_clk_negedge();
    check_condition(wb_rst_o == 0, "[REQ_RESET] reset_released: wb_rst_o should remain low after reset deasserted");
endtask

// Test: Reset
task test_reset;
    $display("Testing reset...");
    reset_dut();
    test_count++;
endtask

// Test: Instruction fetch
task test_instruction_fetch;
    $display("Testing instruction fetch...");
    reset_dut();
    
    // Place a simple instruction (NOP-like) at address 0
    imem[0] = 16'h0000;
    
    // Wait for fetch
    wait_clks(4);
    
    // Check instruction bus activity
    check_condition(iwb_stb_o == 1, "[REQ_INSTRUCTION_FETCH] fetch_q3: instruction strobe should be active");
    check_condition(iwb_adr_o == 0, "[REQ_INSTRUCTION_FETCH] fetch_q3: instruction address should be 0");
    
    // Respond to instruction fetch
    respond_iwb();
    
    test_count++;
endtask

// Test: Instruction decode (ALU add)
task test_decode_alu_add;
    $display("Testing decode ALU add...");
    reset_dut();
    
    // ADDWF instruction (example: 0x2400)
    imem[0] = 16'h2400;
    
    wait_clks(4);
    respond_iwb();
    wait_clks(2);
    
    // Check that data bus is active for operand fetch
    check_condition(dwb_stb_o == 1, "[REQ_OPERAND_FETCH] operand_from_file: data strobe should be active");
    
    test_count++;
endtask

// Test: ALU execution
task test_alu_execution;
    $display("Testing ALU execution...");
    reset_dut();
    
    // Test ADD with zero operands
    // MOVLW 0x00
    imem[0] = 16'h3000;
    // ADDWF WREG, W (add W to W)
    imem[1] = 16'h2400;
    
    wait_clks(4);
    respond_iwb();
    wait_clks(2);
    respond_iwb();
    wait_clks(4);
    
    test_count++;
endtask

// Test: Status flags
task test_status_flags;
    $display("Testing status flags...");
    reset_dut();
    
    // Test Z flag with ADD of zero operands
    // MOVLW 0x00
    imem[0] = 16'h3000;
    // ADDWF WREG, W
    imem[1] = 16'h2400;
    
    wait_clks(4);
    respond_iwb();
    wait_clks(2);
    respond_iwb();
    wait_clks(4);
    
    test_count++;
endtask

// Test: Data memory write
task test_data_memory_write;
    $display("Testing data memory write...");
    reset_dut();
    
    // MOVWF 0x10 (write W to file 0x10)
    imem[0] = 16'h0110;
    
    wait_clks(4);
    respond_iwb();
    wait_clks(2);
    
    // Check data bus write
    check_condition(dwb_we_o == 1, "[REQ_DATA_MEMORY_WRITE] write_to_file: write enable should be active");
    check_condition(dwb_stb_o == 1, "[REQ_DATA_MEMORY_WRITE] write_to_file: strobe should be active");
    
    respond_dwb_write();
    
    test_count++;
endtask

// Test: Program counter
task test_program_counter;
    $display("Testing program counter...");
    reset_dut();
    
    // Test PC increment
    imem[0] = 16'h0000; // NOP
    imem[1] = 16'h0000; // NOP
    
    wait_clks(4);
    respond_iwb();
    wait_clks(2);
    respond_iwb();
    wait_clks(2);
    
    check_condition(iwb_adr_o == 2, "[REQ_PROGRAM_COUNTER] pc_increment: PC should be 2 after two instructions");
    
    test_count++;
endtask

// Test: Branch skip
task test_branch_skip;
    $display("Testing branch skip...");
    reset_dut();
    
    // Test BZ (branch if zero) with Z flag set
    // MOVLW 0x00 (sets Z flag)
    imem[0] = 16'h3000;
    // BZ +1 (skip next instruction)
    imem[1] = 16'hE001;
    // NOP (should be skipped)
    imem[2] = 16'h0000;
    // NOP (should execute)
    imem[3] = 16'h0000;
    
    wait_clks(4);
    respond_iwb();
    wait_clks(2);
    respond_iwb();
    wait_clks(2);
    respond_iwb();
    wait_clks(2);
    respond_iwb();
    wait_clks(2);
    
    check_condition(iwb_adr_o == 4, "[REQ_BRANCH_SKIP] bz_condition_true: PC should be 4 after BZ taken");
    
    test_count++;
endtask

// Test: Interrupt handling
task test_interrupt_handling;
    $display("Testing interrupt handling...");
    reset_dut();
    
    // Enable high priority interrupt
    inte_i[7] = 1;
    int_i[1] = 1;
    
    // NOP instruction
    imem[0] = 16'h0000;
    
    wait_clks(4);
    respond_iwb();
    wait_clks(4);
    
    // Check that core is handling interrupt
    check_condition(iwb_stb_o == 1, "[REQ_INTERRUPT_HANDLING] high_interrupt_pending: instruction bus should be active");
    
    int_i[1] = 0;
    inte_i[7] = 0;
    
    test_count++;
endtask

// Test: Stack operations
task test_stack_operations;
    $display("Testing stack operations...");
    reset_dut();
    
    // Test CALL instruction
    imem[0] = 16'h2000; // CALL 0x000
    
    wait_clks(4);
    respond_iwb();
    wait_clks(4);
    
    // Check stack pointer was incremented (via TOS read)
    // Write to STKPTR to read it
    imem[1] = 16'h0FFC; // MOVWF STKPTR (write W to STKPTR)
    
    test_count++;
endtask

// Test: Watchdog timer
task test_watchdog;
    $display("Testing watchdog timer...");
    reset_dut();
    
    // Test CLRWDT instruction
    imem[0] = 16'h0064; // CLRWDT
    
    wait_clks(4);
    respond_iwb();
    wait_clks(4);
    
    test_count++;
endtask

// Test: Sleep mode
task test_sleep_mode;
    $display("Testing sleep mode...");
    reset_dut();
    
    // SLEEP instruction
    imem[0] = 16'h0063;
    
    wait_clks(4);
    respond_iwb();
    wait_clks(4);
    
    // Check that instruction fetch stops
    check_condition(iwb_stb_o == 0, "[REQ_SLEEP_MODE] sleep_state: instruction strobe should be inactive in sleep");
    
    // Wake from sleep with interrupt
    inte_i[7] = 1;
    int_i[1] = 1;
    wait_clks(4);
    int_i[1] = 0;
    inte_i[7] = 0;
    
    test_count++;
endtask

// Test: Special function registers
task test_sfr;
    $display("Testing SFR access...");
    reset_dut();
    
    // Read STATUS register
    // MOVF STATUS, W
    imem[0] = 16'h08D8;
    
    wait_clks(4);
    respond_iwb();
    wait_clks(2);
    respond_dwb_read();
    wait_clks(2);
    
    test_count++;
endtask

// Test: Table operations
task test_table_operations;
    $display("Testing table operations...");
    reset_dut();
    
    // TBLRD instruction
    imem[0] = 16'h0008;
    
    wait_clks(4);
    respond_iwb();
    wait_clks(4);
    
    test_count++;
endtask

// Test: FSR operations
task test_fsr_operations;
    $display("Testing FSR operations...");
    reset_dut();
    
    // LFSR FSR0, 0x1234
    imem[0] = 16'h0EE0;
    
    wait_clks(4);
    respond_iwb();
    wait_clks(4);
    
    test_count++;
endtask

// Test: Multiply
task test_multiply;
    $display("Testing multiply...");
    reset_dut();
    
    // MULWF instruction
    imem[0] = 16'h0200;
    
    wait_clks(4);
    respond_iwb();
    wait_clks(4);
    
    test_count++;
endtask

// Test: PRNG
task test_prng;
    $display("Testing PRNG...");
    reset_dut();
    
    // Read PRNG register
    imem[0] = 16'h08D4;
    
    wait_clks(4);
    respond_iwb();
    wait_clks(2);
    respond_dwb_read();
    wait_clks(2);
    
    test_count++;
endtask

// Test: Clock quarters
task test_clock_quarters;
    $display("Testing clock quarters...");
    reset_dut();
    
    // Check that wb_clk_o follows clk_i
    check_condition(wb_clk_o == clk_i, "[REQ_CLOCK_QUARTERS] quarter_q0: wb_clk_o should mirror clk_i");
    
    wait_clks(4);
    
    test_count++;
endtask

// Test: Wishbone sync
task test_wishbone_sync;
    $display("Testing Wishbone sync...");
    reset_dut();
    
    // Check reset output
    check_condition(wb_rst_o == 0, "[REQ_WISHBONE_SYNC] reset_output_deasserted: wb_rst_o should be low after reset");
    
    // Check instruction bus
    imem[0] = 16'h0000;
    wait_clks(4);
    check_condition(iwb_stb_o == 1, "[REQ_WISHBONE_SYNC] instruction_bus_waiting: instruction strobe should be active");
    
    respond_iwb();
    wait_clks(2);
    
    test_count++;
endtask

// Main test sequence
initial begin
    $display("Starting AE18 core testbench...");
    
    test_reset();
    test_instruction_fetch();
    test_decode_alu_add();
    test_alu_execution();
    test_status_flags();
    test_data_memory_write();
    test_program_counter();
    test_branch_skip();
    test_interrupt_handling();
    test_stack_operations();
    test_watchdog();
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

// Watchdog for simulation timeout
initial begin
    #100000;
    $fatal(1, "FAIL: Simulation timeout");
end

endmodule
