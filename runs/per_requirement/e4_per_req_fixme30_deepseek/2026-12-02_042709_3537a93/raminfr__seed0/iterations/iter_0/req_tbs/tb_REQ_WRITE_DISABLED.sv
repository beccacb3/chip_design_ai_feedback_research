`timescale 1ns/1ps

module tb_REQ_WRITE_DISABLED;
    parameter addr_width = 4;
    parameter data_width = 8;
    parameter depth = 16;
    
    logic clk;
    logic we;
    logic [addr_width-1:0] a;
    logic [addr_width-1:0] dpra;
    logic [data_width-1:0] di;
    logic [data_width-1:0] dpo;
    
    // DUT instantiation
    raminfr #(
        .addr_width(addr_width),
        .data_width(data_width),
        .depth(depth)
    ) dut (
        .clk(clk),
        .we(we),
        .a(a),
        .dpra(dpra),
        .di(di),
        .dpo(dpo)
    );
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    // Test task to write data
    task write_data(input [addr_width-1:0] addr, input [data_width-1:0] data);
        @(negedge clk);
        we = 1;
        a = addr;
        di = data;
        @(posedge clk);
        #1;
        we = 0;
    endtask
    
    // Test task to read data
    task read_data(input [addr_width-1:0] addr, output [data_width-1:0] data);
        @(negedge clk);
        dpra = addr;
        #1;
        data = dpo;
    endtask
    
    // Test task for disabled write with zero data
    task test_disabled_zero_data();
        logic [data_width-1:0] read_val;
        logic [data_width-1:0] expected_val;
        
        // Initialize memory location 0 with known value
        write_data(4'h0, 8'hA5);
        read_data(4'h0, read_val);
        if (read_val !== 8'hA5) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Initial write to address 0 failed");
        end
        
        // Attempt write with we=0 and zero data
        @(negedge clk);
        we = 0;
        a = 4'h0;
        di = 8'h00;
        @(posedge clk);
        #1;
        we = 0;
        
        // Verify memory unchanged
        read_data(4'h0, read_val);
        if (read_val !== 8'hA5) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Memory changed when we=0 with zero data");
        end
        
        // Test another address
        write_data(4'h1, 8'h3C);
        read_data(4'h1, read_val);
        if (read_val !== 8'h3C) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Initial write to address 1 failed");
        end
        
        @(negedge clk);
        we = 0;
        a = 4'h1;
        di = 8'h00;
        @(posedge clk);
        #1;
        we = 0;
        
        read_data(4'h1, read_val);
        if (read_val !== 8'h3C) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Memory changed when we=0 with zero data (addr 1)");
        end
    endtask
    
    // Test task for disabled write with non-zero data
    task test_disabled_nonzero_data();
        logic [data_width-1:0] read_val;
        logic [data_width-1:0] expected_val;
        
        // Initialize memory location 2 with known value
        write_data(4'h2, 8'h5A);
        read_data(4'h2, read_val);
        if (read_val !== 8'h5A) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Initial write to address 2 failed");
        end
        
        // Attempt write with we=0 and non-zero data
        @(negedge clk);
        we = 0;
        a = 4'h2;
        di = 8'hFF;
        @(posedge clk);
        #1;
        we = 0;
        
        // Verify memory unchanged
        read_data(4'h2, read_val);
        if (read_val !== 8'h5A) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Memory changed when we=0 with non-zero data");
        end
        
        // Test with different address and data
        write_data(4'h3, 8'h1E);
        read_data(4'h3, read_val);
        if (read_val !== 8'h1E) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Initial write to address 3 failed");
        end
        
        @(negedge clk);
        we = 0;
        a = 4'h3;
        di = 8'hE1;
        @(posedge clk);
        #1;
        we = 0;
        
        read_data(4'h3, read_val);
        if (read_val !== 8'h1E) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Memory changed when we=0 with non-zero data (addr 3)");
        end
        
        // Test with all addresses to ensure no writes occur
        for (int i = 0; i < depth; i++) begin
            // Initialize each address with unique value
            write_data(i[addr_width-1:0], i[data_width-1:0]);
            read_data(i[addr_width-1:0], read_val);
            if (read_val !== i[data_width-1:0]) begin
                $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Initial write to address %0d failed", i);
            end
            
            // Attempt write with we=0
            @(negedge clk);
            we = 0;
            a = i[addr_width-1:0];
            di = ~i[data_width-1:0]; // Different data
            @(posedge clk);
            #1;
            we = 0;
            
            // Verify unchanged
            read_data(i[addr_width-1:0], read_val);
            if (read_val !== i[data_width-1:0]) begin
                $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Memory changed at address %0d when we=0", i);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        
        // Wait for reset/initialization
        #20;
        
        // Run tests
        test_disabled_zero_data();
        test_disabled_nonzero_data();
        
        // Additional edge case: write to same address as read
        write_data(4'h5, 8'h77);
        read_data(4'h5, dpra);
        #1;
        
        // Attempt disabled write to same address
        @(negedge clk);
        we = 0;
        a = 4'h5;
        di = 8'h88;
        @(posedge clk);
        #1;
        we = 0;
        
        // Verify unchanged
        read_data(4'h5, dpra);
        #1;
        if (dpo !== 8'h77) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Memory changed at address 5 when we=0");
        end
        
        // Test with we=0 for multiple clock cycles
        write_data(4'h6, 8'h99);
        read_data(4'h6, dpra);
        #1;
        
        @(negedge clk);
        we = 0;
        a = 4'h6;
        di = 8'h66;
        repeat (3) @(posedge clk);
        #1;
        we = 0;
        
        read_data(4'h6, dpra);
        #1;
        if (dpo !== 8'h99) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Memory changed at address 6 after multiple cycles with we=0");
        end
        
        // Test boundary addresses
        write_data(4'hF, 8'h0F);
        read_data(4'hF, dpra);
        #1;
        
        @(negedge clk);
        we = 0;
        a = 4'hF;
        di = 8'hF0;
        @(posedge clk);
        #1;
        we = 0;
        
        read_data(4'hF, dpra);
        #1;
        if (dpo !== 8'h0F) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Memory changed at boundary address F when we=0");
        end
        
        // Test address 0 boundary
        write_data(4'h0, 8'h01);
        read_data(4'h0, dpra);
        #1;
        
        @(negedge clk);
        we = 0;
        a = 4'h0;
        di = 8'h10;
        @(posedge clk);
        #1;
        we = 0;
        
        read_data(4'h0, dpra);
        #1;
        if (dpo !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Memory changed at boundary address 0 when we=0");
        end
        
        $display("PASS: [REQ_WRITE_DISABLED]");
        $finish;
    end
    
endmodule
