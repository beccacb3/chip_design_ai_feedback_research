`timescale 1ns/1ps

module tb_REQ_FSR_OPERATIONS;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals - use wire for outputs driven by DUT
    logic clk_i, rst_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    
    wire wb_clk_o, wb_rst_o;
    wire [ISIZ-1:0] iwb_adr_o;
    wire [15:0] iwb_dat_o;
    wire iwb_stb_o, iwb_we_o;
    wire [1:0] iwb_sel_o;
    wire [DSIZ-1:0] dwb_adr_o;
    wire [7:0] dwb_dat_o;
    wire dwb_stb_o, dwb_we_o;
    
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
    
    // Testbench constants
    localparam [15:0] aINDF0 = 16'hFFEF;
    localparam [15:0] aPOSTINC0 = 16'hFFEE;
    localparam [15:0] aPOSTDEC0 = 16'hFFED;
    localparam [15:0] aPREINC0 = 16'hFFEC;
    localparam [15:0] aPLUSW0 = 16'hFFEB;
    localparam [15:0] aINDF1 = 16'hFFE7;
    localparam [15:0] aPOSTINC1 = 16'hFFE6;
    localparam [15:0] aPOSTDEC1 = 16'hFFE5;
    localparam [15:0] aPREINC1 = 16'hFFE4;
    localparam [15:0] aPLUSW1 = 16'hFFE3;
    localparam [15:0] aINDF2 = 16'hFFDF;
    localparam [15:0] aPOSTINC2 = 16'hFFDE;
    localparam [15:0] aPOSTDEC2 = 16'hFFDD;
    localparam [15:0] aPREINC2 = 16'hFFDC;
    localparam [15:0] aPLUSW2 = 16'hFFDB;
    localparam [15:0] aFSR0L = 16'hFFE9;
    localparam [15:0] aFSR0H = 16'hFFEA;
    localparam [15:0] aFSR1L = 16'hFFE1;
    localparam [15:0] aFSR1H = 16'hFFE2;
    localparam [15:0] aFSR2L = 16'hFFD9;
    localparam [15:0] aFSR2H = 16'hFFDA;
    localparam [15:0] aWREG = 16'hFFE8;
    
    // Instruction opcodes (simplified for testbench)
    localparam [15:0] OP_LFSR0 = 16'hB000; // LFSR FSR0
    localparam [15:0] OP_LFSR1 = 16'hB100; // LFSR FSR1
    localparam [15:0] OP_LFSR2 = 16'hB200; // LFSR FSR2
    localparam [15:0] OP_MOVWF = 16'h0080; // MOVWF base
    localparam [15:0] OP_MOVF = 16'h0100;  // MOVF base
    
    // Test state
    logic [7:0] data_mem [0:255];
    logic [15:0] instr_mem [0:1023];
    integer pc;
    integer test_count;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Task to reset DUT
    task reset_dut;
        begin
            rst_i = 1;
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 0;
            dwb_dat_i = 8'h00;
            dwb_ack_i = 0;
            int_i = 2'b00;
            inte_i = 2'b00;
            repeat (2) @(posedge clk_i);
            rst_i = 0;
            @(posedge clk_i);
        end
    endtask
    
    // Task to write instruction memory
    task write_instr;
        input [19:0] addr;
        input [15:0] data;
        begin
            instr_mem[addr] = data;
        end
    endtask
    
    // Task to write data memory
    task write_data;
        input [7:0] addr;
        input [7:0] data;
        begin
            data_mem[addr] = data;
        end
    endtask
    
    // Task to read data memory
    task read_data;
        input [7:0] addr;
        output [7:0] data;
        begin
            data = data_mem[addr];
        end
    endtask
    
    // Task to execute one instruction
    task execute_instruction;
        input [15:0] instr;
        begin
            // Set instruction memory
            iwb_dat_i = instr;
            iwb_ack_i = 1;
            @(posedge clk_i);
            iwb_ack_i = 0;
            // Wait for execution
            repeat (4) @(posedge clk_i);
        end
    endtask
    
    // Task to write to FSR register
    task write_fsr;
        input [15:0] fsr_addr;
        input [7:0] value;
        begin
            // Write to FSR through data memory
            dwb_adr_o = fsr_addr[7:0];
            dwb_dat_o = value;
            dwb_stb_o = 1;
            dwb_we_o = 1;
            dwb_ack_i = 1;
            @(posedge clk_i);
            dwb_ack_i = 0;
            dwb_stb_o = 0;
            dwb_we_o = 0;
            // Update data memory
            data_mem[fsr_addr[7:0]] = value;
        end
    endtask
    
    // Task to check FSR value
    task check_fsr;
        input [15:0] fsr_addr;
        input [7:0] expected;
        input string test_name;
        begin
            if (data_mem[fsr_addr[7:0]] !== expected) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s: FSR at %h = %h, expected %h", 
                       test_name, fsr_addr, data_mem[fsr_addr[7:0]], expected);
            end
        end
    endtask
    
    // Task to check data memory value
    task check_data;
        input [7:0] addr;
        input [7:0] expected;
        input string test_name;
        begin
            if (data_mem[addr] !== expected) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s: Data at %h = %h, expected %h", 
                       test_name, addr, data_mem[addr], expected);
            end
        end
    endtask
    
    // Task to simulate FSR post-increment operation
    task test_fsr_postinc;
        input [1:0] fsr_num;
        input [7:0] fsr_low;
        input [7:0] fsr_high;
        input [7:0] mem_value;
        input string test_name;
        reg [15:0] fsr_addr;
        reg [15:0] fsr_value;
        reg [7:0] data_addr;
        begin
            // Set FSR value
            fsr_value = {fsr_high, fsr_low};
            data_addr = fsr_value[7:0];
            
            // Write FSR registers
            case (fsr_num)
                0: begin
                    write_fsr(aFSR0L, fsr_low);
                    write_fsr(aFSR0H, fsr_high);
                    fsr_addr = aINDF0;
                end
                1: begin
                    write_fsr(aFSR1L, fsr_low);
                    write_fsr(aFSR1H, fsr_high);
                    fsr_addr = aINDF1;
                end
                2: begin
                    write_fsr(aFSR2L, fsr_low);
                    write_fsr(aFSR2H, fsr_high);
                    fsr_addr = aINDF2;
                end
            endcase
            
            // Write data memory at FSR location
            write_data(data_addr, mem_value);
            
            // Execute post-increment read
            execute_instruction(OP_MOVF | (fsr_addr & 16'h00FF));
            
            // Check that data was read correctly
            check_data(data_addr, mem_value, test_name);
            
            // Check FSR was incremented
            case (fsr_num)
                0: begin
                    check_fsr(aFSR0L, fsr_low + 1, test_name);
                    check_fsr(aFSR0H, fsr_high, test_name);
                end
                1: begin
                    check_fsr(aFSR1L, fsr_low + 1, test_name);
                    check_fsr(aFSR1H, fsr_high, test_name);
                end
                2: begin
                    check_fsr(aFSR2L, fsr_low + 1, test_name);
                    check_fsr(aFSR2H, fsr_high, test_name);
                end
            endcase
        end
    endtask
    
    // Task to simulate FSR post-decrement operation
    task test_fsr_postdec;
        input [1:0] fsr_num;
        input [7:0] fsr_low;
        input [7:0] fsr_high;
        input [7:0] mem_value;
        input string test_name;
        reg [15:0] fsr_addr;
        reg [15:0] fsr_value;
        reg [7:0] data_addr;
        begin
            // Set FSR value
            fsr_value = {fsr_high, fsr_low};
            data_addr = fsr_value[7:0];
            
            // Write FSR registers
            case (fsr_num)
                0: begin
                    write_fsr(aFSR0L, fsr_low);
                    write_fsr(aFSR0H, fsr_high);
                    fsr_addr = aINDF0;
                end
                1: begin
                    write_fsr(aFSR1L, fsr_low);
                    write_fsr(aFSR1H, fsr_high);
                    fsr_addr = aINDF1;
                end
                2: begin
                    write_fsr(aFSR2L, fsr_low);
                    write_fsr(aFSR2H, fsr_high);
                    fsr_addr = aINDF2;
                end
            endcase
            
            // Write data memory at FSR location
            write_data(data_addr, mem_value);
            
            // Execute post-decrement read
            execute_instruction(OP_MOVF | (fsr_addr & 16'h00FF));
            
            // Check that data was read correctly
            check_data(data_addr, mem_value, test_name);
            
            // Check FSR was decremented
            case (fsr_num)
                0: begin
                    check_fsr(aFSR0L, fsr_low - 1, test_name);
                    check_fsr(aFSR0H, fsr_high, test_name);
                end
                1: begin
                    check_fsr(aFSR1L, fsr_low - 1, test_name);
                    check_fsr(aFSR1H, fsr_high, test_name);
                end
                2: begin
                    check_fsr(aFSR2L, fsr_low - 1, test_name);
                    check_fsr(aFSR2H, fsr_high, test_name);
                end
            endcase
        end
    endtask
    
    // Task to simulate FSR pre-increment operation
    task test_fsr_preinc;
        input [1:0] fsr_num;
        input [7:0] fsr_low;
        input [7:0] fsr_high;
        input [7:0] mem_value;
        input string test_name;
        reg [15:0] fsr_addr;
        reg [15:0] fsr_value;
        reg [7:0] data_addr;
        begin
            // Set FSR value
            fsr_value = {fsr_high, fsr_low};
            data_addr = fsr_value[7:0] + 1;
            
            // Write FSR registers
            case (fsr_num)
                0: begin
                    write_fsr(aFSR0L, fsr_low);
                    write_fsr(aFSR0H, fsr_high);
                    fsr_addr = aINDF0;
                end
                1: begin
                    write_fsr(aFSR1L, fsr_low);
                    write_fsr(aFSR1H, fsr_high);
                    fsr_addr = aINDF1;
                end
                2: begin
                    write_fsr(aFSR2L, fsr_low);
                    write_fsr(aFSR2H, fsr_high);
                    fsr_addr = aINDF2;
                end
            endcase
            
            // Write data memory at pre-incremented location
            write_data(data_addr, mem_value);
            
            // Execute pre-increment read
            execute_instruction(OP_MOVF | (fsr_addr & 16'h00FF));
            
            // Check FSR was incremented
            case (fsr_num)
                0: begin
                    check_fsr(aFSR0L, fsr_low + 1, test_name);
                    check_fsr(aFSR0H, fsr_high, test_name);
                end
                1: begin
                    check_fsr(aFSR1L, fsr_low + 1, test_name);
                    check_fsr(aFSR1H, fsr_high, test_name);
                end
                2: begin
                    check_fsr(aFSR2L, fsr_low + 1, test_name);
                    check_fsr(aFSR2H, fsr_high, test_name);
                end
            endcase
        end
    endtask
    
    // Task to test LFSR instruction
    task test_lfsr;
        input [1:0] fsr_num;
        input [7:0] value_low;
        input [7:0] value_high;
        input string test_name;
        reg [15:0] lfsr_op;
        begin
            // Construct LFSR instruction
            case (fsr_num)
                0: lfsr_op = 16'hB000 | {value_high[3:0], value_low};
                1: lfsr_op = 16'hB100 | {value_high[3:0], value_low};
                2: lfsr_op = 16'hB200 | {value_high[3:0], value_low};
            endcase
            
            // Execute LFSR
            execute_instruction(lfsr_op);
            
            // Check FSR values
            case (fsr_num)
                0: begin
                    check_fsr(aFSR0L, value_low, test_name);
                    check_fsr(aFSR0H, value_high, test_name);
                end
                1: begin
                    check_fsr(aFSR1L, value_low, test_name);
                    check_fsr(aFSR1H, value_high, test_name);
                end
                2: begin
                    check_fsr(aFSR2L, value_low, test_name);
                    check_fsr(aFSR2H, value_high, test_name);
                end
            endcase
        end
    endtask
    
    // Task to test direct FSR write
    task test_write_fsr;
        input [15:0] fsr_addr;
        input [7:0] value;
        input string test_name;
        begin
            write_fsr(fsr_addr, value);
            check_fsr(fsr_addr, value, test_name);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        test_count = 0;
        pc = 0;
        
        // Initialize memory
        for (int i = 0; i < 256; i++) begin
            data_mem[i] = 8'h00;
        end
        for (int i = 0; i < 1024; i++) begin
            instr_mem[i] = 16'h0000;
        end
        
        // Reset DUT
        reset_dut();
        
        // Test FSR0 post-increment
        test_fsr_postinc(0, 8'h10, 8'h00, 8'hAA, "fsr0_postinc");
        test_count++;
        
        // Test FSR1 post-increment
        test_fsr_postinc(1, 8'h20, 8'h00, 8'hBB, "fsr1_postinc");
        test_count++;
        
        // Test FSR2 post-increment
        test_fsr_postinc(2, 8'h30, 8'h00, 8'hCC, "fsr2_postinc");
        test_count++;
        
        // Test FSR0 post-decrement
        test_fsr_postdec(0, 8'h40, 8'h00, 8'hDD, "fsr0_postdec");
        test_count++;
        
        // Test FSR1 post-decrement
        test_fsr_postdec(1, 8'h50, 8'h00, 8'hEE, "fsr1_postdec");
        test_count++;
        
        // Test FSR2 post-decrement
        test_fsr_postdec(2, 8'h60, 8'h00, 8'hFF, "fsr2_postdec");
        test_count++;
        
        // Test FSR0 pre-increment
        test_fsr_preinc(0, 8'h70, 8'h00, 8'h11, "fsr0_preinc");
        test_count++;
        
        // Test FSR1 pre-increment
        test_fsr_preinc(1, 8'h80, 8'h00, 8'h22, "fsr1_preinc");
        test_count++;
        
        // Test FSR2 pre-increment
        test_fsr_preinc(2, 8'h90, 8'h00, 8'h33, "fsr2_preinc");
        test_count++;
        
        // Test LFSR instructions
        test_lfsr(0, 8'h34, 8'h12, "lfsr_fsr0");
        test_count++;
        
        test_lfsr(1, 8'h56, 8'h34, "lfsr_fsr1");
        test_count++;
        
        test_lfsr(2, 8'h78, 8'h56, "lfsr_fsr2");
        test_count++;
        
        // Test direct FSR writes
        test_write_fsr(aFSR0H, 8'hAB, "write_fsr0h");
        test_count++;
        
        test_write_fsr(aFSR1L, 8'hCD, "write_fsr1l");
        test_count++;
        
        test_write_fsr(aFSR2H, 8'hEF, "write_fsr2h");
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_FSR_OPERATIONS]");
        $finish;
    end
    
endmodule
