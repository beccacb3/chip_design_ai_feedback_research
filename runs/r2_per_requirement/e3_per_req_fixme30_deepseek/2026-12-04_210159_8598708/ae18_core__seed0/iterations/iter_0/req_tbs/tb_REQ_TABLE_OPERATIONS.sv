`timescale 1ns/1ps

module tb_REQ_TABLE_OPERATIONS;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic clk_i, rst_i;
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
    logic wb_clk_o, wb_rst_o;
    
    // Testbench control
    integer errors = 0;
    
    // Instruction memory model
    logic [15:0] imem [0:2**ISIZ-1];
    logic [15:0] imem_data;
    
    // Data memory model
    logic [7:0] dmem [0:2**DSIZ-1];
    logic [7:0] dmem_data;
    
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
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Instruction memory access
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_dat_i <= imem[iwb_adr_o];
            iwb_ack_i <= 1;
        end else if (iwb_stb_o && iwb_we_o) begin
            imem[iwb_adr_o] <= iwb_dat_o;
            iwb_ack_i <= 1;
        end else begin
            iwb_ack_i <= 0;
        end
    end
    
    // Data memory access
    always @(posedge clk_i) begin
        if (dwb_stb_o && !dwb_we_o) begin
            dwb_dat_i <= dmem[dwb_adr_o];
            dwb_ack_i <= 1;
        end else if (dwb_stb_o && dwb_we_o) begin
            dmem[dwb_adr_o] <= dwb_dat_o;
            dwb_ack_i <= 1;
        end else begin
            dwb_ack_i <= 0;
        end
    end
    
    // Helper task to write instruction memory
    task write_instruction(input [ISIZ-1:0] addr, input [15:0] data);
        imem[addr] = data;
    endtask
    
    // Helper task to write data memory
    task write_data(input [DSIZ-1:0] addr, input [7:0] data);
        dmem[addr] = data;
    endtask
    
    // Helper task to read data memory
    task read_data(input [DSIZ-1:0] addr, output [7:0] data);
        data = dmem[addr];
    endtask
    
    // Helper task to reset DUT
    task reset_dut();
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        repeat(4) @(posedge clk_i);
        rst_i = 0;
        repeat(2) @(posedge clk_i);
    endtask
    
    // Helper task to execute instructions
    task execute_instructions(input int num_instr);
        repeat(num_instr) @(posedge clk_i);
    endtask
    
    // Helper task to setup table pointer
    task setup_tblptr(input [19:0] addr);
        // Write TBLPTRU, TBLPTRH, TBLPTRL via data memory
        write_data(12'hFF8, addr[19:16]); // TBLPTRU
        write_data(12'hFF7, addr[15:8]);  // TBLPTRH
        write_data(12'hFF6, addr[7:0]);   // TBLPTRL
    endtask
    
    // Helper task to read TABLAT
    task read_tablat(output [7:0] data);
        read_data(12'hFF5, data); // TABLAT
    endtask
    
    // Helper task to write TABLAT
    task write_tablat(input [7:0] data);
        write_data(12'hFF5, data); // TABLAT
    endtask
    
    // Helper task to read TBLPTR
    task read_tblptr(output [19:0] addr);
        logic [7:0] lo, mid, hi;
        read_data(12'hFF6, lo);  // TBLPTRL
        read_data(12'hFF7, mid); // TBLPTRH
        read_data(12'hFF8, hi);  // TBLPTRU
        addr = {hi, mid, lo};
    endtask
    
    // Test: Table Read
    task test_table_read();
        logic [7:0] expected_data, actual_data;
        logic [19:0] tblptr;
        
        $display("Testing table_read...");
        reset_dut();
        
        // Setup: write data to instruction memory and set TBLPTR
        imem[20'h12345] = 16'hAB12;
        setup_tblptr(20'h12345);
        
        // Execute TBLRD instruction (opcode: 0000 0000 0000 1000)
        write_instruction(20'h0, 16'h0008);
        execute_instructions(10);
        
        // Check TABLAT
        read_tablat(actual_data);
        expected_data = 8'h12; // Low byte first
        if (actual_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read: TABLAT mismatch. Expected %02h, got %02h", expected_data, actual_data);
        end
        
        // Check TBLPTR unchanged
        read_tblptr(tblptr);
        if (tblptr !== 20'h12345) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read: TBLPTR changed. Expected 12345, got %05h", tblptr);
        end
    endtask
    
    // Test: Table Read Increment
    task test_table_read_inc();
        logic [7:0] expected_data, actual_data;
        logic [19:0] tblptr;
        
        $display("Testing table_read_inc...");
        reset_dut();
        
        // Setup
        imem[20'h12345] = 16'hAB12;
        imem[20'h12346] = 16'hCD34;
        setup_tblptr(20'h12345);
        
        // Execute TBLRD*+ (opcode: 0000 0000 0000 1001)
        write_instruction(20'h0, 16'h0009);
        execute_instructions(10);
        
        // Check TABLAT
        read_tablat(actual_data);
        expected_data = 8'h12;
        if (actual_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_inc: TABLAT mismatch. Expected %02h, got %02h", expected_data, actual_data);
        end
        
        // Check TBLPTR incremented
        read_tblptr(tblptr);
        if (tblptr !== 20'h12346) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_inc: TBLPTR not incremented. Expected 12346, got %05h", tblptr);
        end
    endtask
    
    // Test: Table Read Decrement
    task test_table_read_dec();
        logic [7:0] expected_data, actual_data;
        logic [19:0] tblptr;
        
        $display("Testing table_read_dec...");
        reset_dut();
        
        // Setup
        imem[20'h12345] = 16'hAB12;
        imem[20'h12344] = 16'hCD34;
        setup_tblptr(20'h12345);
        
        // Execute TBLRD*- (opcode: 0000 0000 0000 1010)
        write_instruction(20'h0, 16'h000A);
        execute_instructions(10);
        
        // Check TABLAT
        read_tablat(actual_data);
        expected_data = 8'h12;
        if (actual_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_dec: TABLAT mismatch. Expected %02h, got %02h", expected_data, actual_data);
        end
        
        // Check TBLPTR decremented
        read_tblptr(tblptr);
        if (tblptr !== 20'h12344) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_dec: TBLPTR not decremented. Expected 12344, got %05h", tblptr);
        end
    endtask
    
    // Test: Table Read Pre-increment
    task test_table_read_pre();
        logic [7:0] expected_data, actual_data;
        logic [19:0] tblptr;
        
        $display("Testing table_read_pre...");
        reset_dut();
        
        // Setup
        imem[20'h12345] = 16'hAB12;
        imem[20'h12346] = 16'hCD34;
        setup_tblptr(20'h12345);
        
        // Execute TBLRD+* (opcode: 0000 0000 0000 1011)
        write_instruction(20'h0, 16'h000B);
        execute_instructions(10);
        
        // Check TABLAT - should read from incremented address
        read_tablat(actual_data);
        expected_data = 8'h34;
        if (actual_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_pre: TABLAT mismatch. Expected %02h, got %02h", expected_data, actual_data);
        end
        
        // Check TBLPTR incremented
        read_tblptr(tblptr);
        if (tblptr !== 20'h12346) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_read_pre: TBLPTR not incremented. Expected 12346, got %05h", tblptr);
        end
    endtask
    
    // Test: Table Write
    task test_table_write();
        logic [7:0] actual_data;
        logic [19:0] tblptr;
        
        $display("Testing table_write...");
        reset_dut();
        
        // Setup
        setup_tblptr(20'h12345);
        write_tablat(8'hAB);
        
        // Execute TBLWT (opcode: 0000 0000 0000 1100)
        write_instruction(20'h0, 16'h000C);
        execute_instructions(10);
        
        // Check instruction memory written
        if (imem[20'h12345] !== 16'h00AB) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write: Instruction memory not written. Expected 00AB, got %04h", imem[20'h12345]);
        end
        
        // Check TBLPTR unchanged
        read_tblptr(tblptr);
        if (tblptr !== 20'h12345) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write: TBLPTR changed. Expected 12345, got %05h", tblptr);
        end
    endtask
    
    // Test: Table Write Increment
    task test_table_write_inc();
        logic [19:0] tblptr;
        
        $display("Testing table_write_inc...");
        reset_dut();
        
        // Setup
        setup_tblptr(20'h12345);
        write_tablat(8'hAB);
        
        // Execute TBLWT*+ (opcode: 0000 0000 0000 1101)
        write_instruction(20'h0, 16'h000D);
        execute_instructions(10);
        
        // Check instruction memory written
        if (imem[20'h12345] !== 16'h00AB) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_inc: Instruction memory not written. Expected 00AB, got %04h", imem[20'h12345]);
        end
        
        // Check TBLPTR incremented
        read_tblptr(tblptr);
        if (tblptr !== 20'h12346) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_inc: TBLPTR not incremented. Expected 12346, got %05h", tblptr);
        end
    endtask
    
    // Test: Table Write Decrement
    task test_table_write_dec();
        logic [19:0] tblptr;
        
        $display("Testing table_write_dec...");
        reset_dut();
        
        // Setup
        setup_tblptr(20'h12345);
        write_tablat(8'hAB);
        
        // Execute TBLWT*- (opcode: 0000 0000 0000 1110)
        write_instruction(20'h0, 16'h000E);
        execute_instructions(10);
        
        // Check instruction memory written
        if (imem[20'h12345] !== 16'h00AB) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_dec: Instruction memory not written. Expected 00AB, got %04h", imem[20'h12345]);
        end
        
        // Check TBLPTR decremented
        read_tblptr(tblptr);
        if (tblptr !== 20'h12344) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_dec: TBLPTR not decremented. Expected 12344, got %05h", tblptr);
        end
    endtask
    
    // Test: Table Write Pre-increment
    task test_table_write_pre();
        logic [19:0] tblptr;
        
        $display("Testing table_write_pre...");
        reset_dut();
        
        // Setup
        setup_tblptr(20'h12345);
        write_tablat(8'hAB);
        
        // Execute TBLWT+* (opcode: 0000 0000 0000 1111)
        write_instruction(20'h0, 16'h000F);
        execute_instructions(10);
        
        // Check instruction memory written at incremented address
        if (imem[20'h12346] !== 16'h00AB) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_pre: Instruction memory not written at incremented address. Expected 00AB, got %04h", imem[20'h12346]);
        end
        
        // Check TBLPTR incremented
        read_tblptr(tblptr);
        if (tblptr !== 20'h12346) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_write_pre: TBLPTR not incremented. Expected 12346, got %05h", tblptr);
        end
    endtask
    
    // Test: Table Pointer Increment
    task test_table_pointer_inc();
        logic [19:0] tblptr;
        
        $display("Testing table_pointer_inc...");
        reset_dut();
        
        // Setup
        setup_tblptr(20'h12345);
        
        // Execute TBLRD*+ (opcode: 0000 0000 0000 1001)
        write_instruction(20'h0, 16'h0009);
        execute_instructions(10);
        
        // Check TBLPTR incremented
        read_tblptr(tblptr);
        if (tblptr !== 20'h12346) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_pointer_inc: TBLPTR not incremented. Expected 12346, got %05h", tblptr);
        end
    endtask
    
    // Test: Table Pointer Decrement
    task test_table_pointer_dec();
        logic [19:0] tblptr;
        
        $display("Testing table_pointer_dec...");
        reset_dut();
        
        // Setup
        setup_tblptr(20'h12345);
        
        // Execute TBLRD*- (opcode: 0000 0000 0000 1010)
        write_instruction(20'h0, 16'h000A);
        execute_instructions(10);
        
        // Check TBLPTR decremented
        read_tblptr(tblptr);
        if (tblptr !== 20'h12344) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] table_pointer_dec: TBLPTR not decremented. Expected 12344, got %05h", tblptr);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize memory
        for (int i = 0; i < 2**ISIZ; i++) imem[i] = 16'h0000;
        for (int i = 0; i < 2**DSIZ; i++) dmem[i] = 8'h00;
        
        // Run all tests
        test_table_read();
        test_table_read_inc();
        test_table_read_dec();
        test_table_read_pre();
        test_table_write();
        test_table_write_inc();
        test_table_write_dec();
        test_table_write_pre();
        test_table_pointer_inc();
        test_table_pointer_dec();
        
        $display("PASS: [REQ_TABLE_OPERATIONS]");
        $finish;
    end
    
endmodule
