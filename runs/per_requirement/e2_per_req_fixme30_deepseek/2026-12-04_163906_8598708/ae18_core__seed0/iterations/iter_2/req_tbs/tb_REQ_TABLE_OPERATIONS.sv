`timescale 1ns/1ps

module tb_REQ_TABLE_OPERATIONS;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // Testbench constants - reduced memory size to avoid compilation timeout
    localparam IMEM_TEST_SIZE = 256;  // Only need small region for table ops
    localparam DMEM_SIZE = 1 << DSIZ;
    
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
    
    // Memory models - use smaller instruction memory
    logic [15:0] instruction_mem [0:IMEM_TEST_SIZE-1];
    logic [7:0] data_mem [0:DMEM_SIZE-1];
    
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
    always #5 clk_i = ~clk_i;
    
    // Instruction memory model - only respond to addresses within test range
    always @(posedge clk_i) begin
        if (iwb_stb_o && iwb_we_o && iwb_adr_o < IMEM_TEST_SIZE) begin
            if (iwb_sel_o[0]) instruction_mem[iwb_adr_o][7:0] <= iwb_dat_o[7:0];
            if (iwb_sel_o[1]) instruction_mem[iwb_adr_o][15:8] <= iwb_dat_o[15:8];
        end
    end
    
    always @(*) begin
        if (iwb_stb_o && !iwb_we_o && iwb_adr_o < IMEM_TEST_SIZE)
            iwb_dat_i = instruction_mem[iwb_adr_o];
        else
            iwb_dat_i = 16'h0000;
    end
    
    // Data memory model
    always @(posedge clk_i) begin
        if (dwb_stb_o && dwb_we_o)
            data_mem[dwb_adr_o] <= dwb_dat_o;
    end
    
    always @(*) begin
        if (dwb_stb_o && !dwb_we_o)
            dwb_dat_i = data_mem[dwb_adr_o];
        else
            dwb_dat_i = 8'h00;
    end
    
    // Acknowledge generation
    always @(posedge clk_i) begin
        iwb_ack_i <= iwb_stb_o;
        dwb_ack_i <= dwb_stb_o;
    end
    
    // Helper tasks
    task reset_dut;
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        repeat(4) @(posedge clk_i);
        rst_i = 0;
        repeat(4) @(posedge clk_i);
    endtask
    
    task load_instruction(input [ISIZ-1:0] addr, input [15:0] instr);
        if (addr < IMEM_TEST_SIZE)
            instruction_mem[addr] = instr;
    endtask
    
    task setup_table_pointer(input [7:0] low, input [7:0] high, input [7:0] upper);
        data_mem[8'hF6] = low;   // TBLPTRL
        data_mem[8'hF7] = high;  // TBLPTRH
        data_mem[8'hF8] = upper; // TBLPTRU
    endtask
    
    task check_table_pointer(input [7:0] exp_low, input [7:0] exp_high, input [7:0] exp_upper, input string test_name);
        if (data_mem[8'hF6] !== exp_low || data_mem[8'hF7] !== exp_high || data_mem[8'hF8] !== exp_upper) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - TBLPTR = %02h%02h%02h, expected %02h%02h%02h", 
                   test_name, data_mem[8'hF8], data_mem[8'hF7], data_mem[8'hF6],
                   exp_upper, exp_high, exp_low);
        end
    endtask
    
    task check_tablat(input [7:0] exp_value, input string test_name);
        if (data_mem[8'hF5] !== exp_value) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] %s - TABLAT = %02h, expected %02h", 
                   test_name, data_mem[8'hF5], exp_value);
        end
    endtask
    
    task execute_instruction(input [15:0] instr, input int cycles);
        load_instruction(0, instr);
        reset_dut;
        repeat(cycles) @(posedge clk_i);
    endtask
    
    // Test: Table read operations
    task test_table_read;
        // Test 1: Table read (no increment)
        setup_table_pointer(8'h10, 8'h00, 8'h00);
        instruction_mem[16'h10] = 16'hA5A5;
        execute_instruction(16'h0008, 20); // TBLRD
        
        check_tablat(8'hA5, "Table read");
        check_table_pointer(8'h10, 8'h00, 8'h00, "Table read pointer unchanged");
    endtask
    
    task test_table_read_inc;
        // Test 2: Table read with increment
        setup_table_pointer(8'h10, 8'h00, 8'h00);
        instruction_mem[16'h10] = 16'hA5A5;
        instruction_mem[16'h11] = 16'h5A5A;
        execute_instruction(16'h0009, 20); // TBLRD*+
        
        check_tablat(8'hA5, "Table read inc");
        check_table_pointer(8'h11, 8'h00, 8'h00, "Table read inc pointer");
    endtask
    
    task test_table_read_dec;
        // Test 3: Table read with decrement
        setup_table_pointer(8'h10, 8'h00, 8'h00);
        instruction_mem[16'h10] = 16'hA5A5;
        instruction_mem[16'h0F] = 16'h5A5A;
        execute_instruction(16'h000A, 20); // TBLRD*-
        
        check_tablat(8'hA5, "Table read dec");
        check_table_pointer(8'h0F, 8'h00, 8'h00, "Table read dec pointer");
    endtask
    
    task test_table_read_pre;
        // Test 4: Table read with pre-increment
        setup_table_pointer(8'h10, 8'h00, 8'h00);
        instruction_mem[16'h11] = 16'hA5A5;
        execute_instruction(16'h000B, 20); // TBLRD+*
        
        check_tablat(8'hA5, "Table read pre");
        check_table_pointer(8'h11, 8'h00, 8'h00, "Table read pre pointer");
    endtask
    
    task test_table_write;
        // Test 5: Table write
        setup_table_pointer(8'h20, 8'h00, 8'h00);
        data_mem[8'hF5] = 8'h3C; // TABLAT
        execute_instruction(16'h000C, 20); // TBLWT
        
        if (instruction_mem[16'h20] !== 16'h003C) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write - mem[20] = %04h, expected 003C", instruction_mem[16'h20]);
        end
        check_table_pointer(8'h20, 8'h00, 8'h00, "Table write pointer unchanged");
    endtask
    
    task test_table_write_inc;
        // Test 6: Table write with increment
        setup_table_pointer(8'h20, 8'h00, 8'h00);
        data_mem[8'hF5] = 8'h3C; // TABLAT
        execute_instruction(16'h000D, 20); // TBLWT*+
        
        if (instruction_mem[16'h20] !== 16'h003C) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write inc - mem[20] = %04h, expected 003C", instruction_mem[16'h20]);
        end
        check_table_pointer(8'h21, 8'h00, 8'h00, "Table write inc pointer");
    endtask
    
    task test_table_write_dec;
        // Test 7: Table write with decrement
        setup_table_pointer(8'h20, 8'h00, 8'h00);
        data_mem[8'hF5] = 8'h3C; // TABLAT
        execute_instruction(16'h000E, 20); // TBLWT*-
        
        if (instruction_mem[16'h20] !== 16'h003C) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write dec - mem[20] = %04h, expected 003C", instruction_mem[16'h20]);
        end
        check_table_pointer(8'h1F, 8'h00, 8'h00, "Table write dec pointer");
    endtask
    
    task test_table_write_pre;
        // Test 8: Table write with pre-increment
        setup_table_pointer(8'h20, 8'h00, 8'h00);
        data_mem[8'hF5] = 8'h3C; // TABLAT
        execute_instruction(16'h000F, 20); // TBLWT+*
        
        if (instruction_mem[16'h21] !== 16'h003C) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write pre - mem[21] = %04h, expected 003C", instruction_mem[16'h21]);
        end
        check_table_pointer(8'h21, 8'h00, 8'h00, "Table write pre pointer");
    endtask
    
    task test_table_pointer_inc;
        // Test 9: Table pointer increment (via TBLRD*+)
        setup_table_pointer(8'h30, 8'h00, 8'h00);
        instruction_mem[16'h30] = 16'hA5A5;
        execute_instruction(16'h0009, 20); // TBLRD*+
        
        check_table_pointer(8'h31, 8'h00, 8'h00, "Table pointer increment");
    endtask
    
    task test_table_pointer_dec;
        // Test 10: Table pointer decrement (via TBLRD*-)
        setup_table_pointer(8'h30, 8'h00, 8'h00);
        instruction_mem[16'h30] = 16'hA5A5;
        execute_instruction(16'h000A, 20); // TBLRD*-
        
        check_table_pointer(8'h2F, 8'h00, 8'h00, "Table pointer decrement");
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
        
        // Initialize memories
        for (int i = 0; i < IMEM_TEST_SIZE; i++) instruction_mem[i] = 16'h0000;
        for (int i = 0; i < DMEM_SIZE; i++) data_mem[i] = 8'h00;
        
        // Run tests
        test_table_read;
        test_table_read_inc;
        test_table_read_dec;
        test_table_read_pre;
        test_table_write;
        test_table_write_inc;
        test_table_write_dec;
        test_table_write_pre;
        test_table_pointer_inc;
        test_table_pointer_dec;
        
        $display("PASS: [REQ_TABLE_OPERATIONS]");
        $finish;
    end
    
    // Watchdog for simulation timeout
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Simulation timeout");
    end
    
endmodule
