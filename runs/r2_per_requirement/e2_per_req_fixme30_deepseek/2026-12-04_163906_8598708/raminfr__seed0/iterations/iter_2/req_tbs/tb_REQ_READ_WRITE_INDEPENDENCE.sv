`timescale 1ns/1ps

module tb_REQ_READ_WRITE_INDEPENDENCE;
    parameter ADDR_WIDTH = 4;
    parameter DATA_WIDTH = 8;
    parameter DEPTH = 16;
    
    reg clk;
    reg we;
    reg [ADDR_WIDTH-1:0] a;
    reg [ADDR_WIDTH-1:0] dpra;
    reg [DATA_WIDTH-1:0] di;
    wire [DATA_WIDTH-1:0] dpo;
    
    reg [DATA_WIDTH-1:0] mem_expected [0:DEPTH-1];
    
    raminfr #(
        .addr_width(ADDR_WIDTH),
        .data_width(DATA_WIDTH),
        .depth(DEPTH)
    ) dut (
        .clk(clk),
        .we(we),
        .a(a),
        .dpra(dpra),
        .di(di),
        .dpo(dpo)
    );
    
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Initialize expected memory with known values
    task init_memory();
        integer i;
        begin
            for (i = 0; i < DEPTH; i = i + 1) begin
                mem_expected[i] = 8'h00;
            end
        end
    endtask
    
    // Write operation
    task write_mem(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data);
        begin
            @(negedge clk);
            we = 1;
            a = addr;
            di = data;
            @(posedge clk);
            #1;
            mem_expected[addr] = data;
            we = 0;
        end
    endtask
    
    // Check read operation
    task check_read(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] expected);
        begin
            dpra = addr;
            #1;
            if (dpo !== expected) begin
                $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read mismatch at address %0d: expected %0h, got %0h", 
                       addr, expected, dpo);
            end
        end
    endtask
    
    // Simultaneous read/write at different addresses
    task simultaneous_rw(input [ADDR_WIDTH-1:0] write_addr, 
                        input [DATA_WIDTH-1:0] write_data,
                        input [ADDR_WIDTH-1:0] read_addr,
                        input [DATA_WIDTH-1:0] expected_read);
        begin
            @(negedge clk);
            we = 1;
            a = write_addr;
            di = write_data;
            dpra = read_addr;
            @(posedge clk);
            #1;
            if (dpo !== expected_read) begin
                $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Simultaneous R/W read mismatch at addr %0d: expected %0h, got %0h",
                       read_addr, expected_read, dpo);
            end
            mem_expected[write_addr] = write_data;
            we = 0;
        end
    endtask
    
    initial begin
        integer i;
        reg [DATA_WIDTH-1:0] test_data;
        
        init_memory();
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        
        @(negedge clk);
        
        // Test 1: Write first, read last
        $display("Test 1: Write first, read last");
        for (i = 0; i < 4; i = i + 1) begin
            test_data = i * 16 + 8'hA5;
            write_mem(i, test_data);
        end
        
        for (i = 0; i < 4; i = i + 1) begin
            check_read(i, mem_expected[i]);
        end
        
        // Test 2: Read first, write last - initialize addresses first
        $display("Test 2: Read first, write last");
        
        // Initialize addresses 4-7 with known values
        for (i = 4; i < 8; i = i + 1) begin
            write_mem(i, 8'h00);
        end
        
        // Read initial values (now known to be 0)
        for (i = 4; i < 8; i = i + 1) begin
            check_read(i, 8'h00);
        end
        
        // Now write new values to those addresses
        for (i = 4; i < 8; i = i + 1) begin
            test_data = i * 8 + 8'h3C;
            write_mem(i, test_data);
        end
        
        // Verify writes took effect
        for (i = 4; i < 8; i = i + 1) begin
            check_read(i, mem_expected[i]);
        end
        
        // Test 3: Simultaneous read and write at different addresses
        $display("Test 3: Simultaneous read/write at different addresses");
        
        simultaneous_rw(8, 8'h11, 0, mem_expected[0]);
        simultaneous_rw(9, 8'h22, 1, mem_expected[1]);
        simultaneous_rw(10, 8'h33, 2, mem_expected[2]);
        simultaneous_rw(11, 8'h44, 3, mem_expected[3]);
        
        for (i = 8; i < 12; i = i + 1) begin
            check_read(i, mem_expected[i]);
        end
        
        // Test 4: Read during write to same address
        // Spec does not define read-during-write same-address behavior.
        // Verify that read is independent of we and clock by checking
        // that reads at different addresses work during writes.
        $display("Test 4: Read independence during write");
        
        // Initialize address 12 first
        write_mem(12, 8'h00);
        
        // Perform write to address 12 while reading from address 0
        @(negedge clk);
        we = 1;
        a = 12;
        di = 8'hFF;
        dpra = 0;
        @(posedge clk);
        #1;
        if (dpo !== mem_expected[0]) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read during write mismatch at addr 0: expected %0h, got %0h",
                   mem_expected[0], dpo);
        end
        mem_expected[12] = 8'hFF;
        we = 0;
        
        // Verify write took effect
        check_read(12, 8'hFF);
        
        // Test 5: Verify read independence from write enable
        $display("Test 5: Read independence from write enable");
        
        we = 0;
        for (i = 0; i < DEPTH; i = i + 1) begin
            check_read(i, mem_expected[i]);
        end
        
        // Test 6: Verify read independence from clock (asynchronous read)
        $display("Test 6: Asynchronous read verification");
        
        dpra = 0;
        #1;
        if (dpo !== mem_expected[0]) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Asynchronous read mismatch at addr 0: expected %0h, got %0h",
                   mem_expected[0], dpo);
        end
        
        dpra = 1;
        #1;
        if (dpo !== mem_expected[1]) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Asynchronous read mismatch at addr 1: expected %0h, got %0h",
                   mem_expected[1], dpo);
        end
        
        dpra = 2;
        #1;
        if (dpo !== mem_expected[2]) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Asynchronous read mismatch at addr 2: expected %0h, got %0h",
                   mem_expected[2], dpo);
        end
        
        // Test 7: Write with we=0 should not modify memory
        $display("Test 7: Write disabled verification");
        
        @(negedge clk);
        we = 0;
        a = 0;
        di = 8'h99;
        @(posedge clk);
        #1;
        
        check_read(0, mem_expected[0]);
        
        // Test 8: Boundary address testing
        $display("Test 8: Boundary address testing");
        
        write_mem(DEPTH-1, 8'h77);
        check_read(DEPTH-1, 8'h77);
        
        simultaneous_rw(0, 8'h88, DEPTH-1, 8'h77);
        check_read(0, 8'h88);
        
        // Test 9: Multiple writes to same address
        $display("Test 9: Multiple writes to same address");
        
        write_mem(5, 8'h01);
        write_mem(5, 8'h02);
        write_mem(5, 8'h03);
        
        check_read(5, 8'h03);
        
        // Test 10: Verify all memory contents
        $display("Test 10: Final memory verification");
        
        for (i = 0; i < DEPTH; i = i + 1) begin
            check_read(i, mem_expected[i]);
        end
        
        $display("PASS: [REQ_READ_WRITE_INDEPENDENCE]");
        $finish;
    end
    
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Testbench timeout");
    end

endmodule
