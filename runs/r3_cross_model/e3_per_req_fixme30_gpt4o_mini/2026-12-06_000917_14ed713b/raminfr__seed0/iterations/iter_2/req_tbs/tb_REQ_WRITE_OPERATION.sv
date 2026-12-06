module tb_REQ_WRITE_OPERATION;

    // Parameters for the DUT
    parameter addr_width = 4;
    parameter data_width = 8;
    parameter depth = 16;

    // DUT signals
    reg clk;
    reg we;
    reg [addr_width-1:0] a;
    reg [addr_width-1:0] dpra;
    reg [data_width-1:0] di;
    wire [data_width-1:0] dpo;

    // Instantiate the DUT
    raminfr #(.addr_width(addr_width), .data_width(data_width), .depth(depth)) dut (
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
        forever #5 clk = ~clk; // 10 time units period
    end

    // Task to perform write operation and check
    task write_and_check(input [addr_width-1:0] addr, input [data_width-1:0] data);
        begin
            // Write data
            we = 1;
            a = addr;
            di = data;
            @(posedge clk); // Wait for clock edge
            we = 0; // Disable write

            // Set read address to the same as write
            dpra = addr; 
            @(posedge clk); // Wait for next clock edge to sample output

            // Check if data is written correctly
            if (dpo !== data) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Data mismatch at address %0h: expected %0h, got %0h", addr, data, dpo);
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;

        // Initialize memory by writing known values to all addresses
        for (int i = 0; i < depth; i++) begin
            write_and_check(i[addr_width-1:0], 8'h00); // Initialize with zero
        end

        // Test cases
        // Write to first address
        write_and_check(4'b0000, 8'hAA); // Write non-zero data
        // Write to last address
        write_and_check(4'b1111, 8'hBB); // Write non-zero data
        // Write zero data
        write_and_check(4'b0010, 8'h00); // Write zero data
        // Write non-zero data again
        write_and_check(4'b0011, 8'hCC); // Write non-zero data

        // If all checks pass
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end

endmodule
