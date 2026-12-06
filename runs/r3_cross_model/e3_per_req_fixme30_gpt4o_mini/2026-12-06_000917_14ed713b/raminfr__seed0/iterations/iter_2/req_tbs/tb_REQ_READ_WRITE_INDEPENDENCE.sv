module tb_REQ_READ_WRITE_INDEPENDENCE;

    // Parameters
    parameter addr_width = 4;
    parameter data_width = 8;
    parameter depth = 16;

    // DUT Signals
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

    // Task to write data to RAM
    task write_data(input [addr_width-1:0] addr, input [data_width-1:0] data);
        begin
            we = 1; // Enable write
            a = addr;
            di = data;
            @(posedge clk); // Wait for clock edge
            we = 0; // Disable write
        end
    endtask

    // Task to read data from RAM
    task read_data(input [addr_width-1:0] addr, output [data_width-1:0] data_out);
        begin
            dpra = addr;
            data_out = dpo; // Read data asynchronously
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;

        // Test Case 1: Write first, then read last
        write_data(4'b0001, 8'hAA); // Write 0xAA to address 1
        #10; // Wait for sufficient time to ensure write has settled
        read_data(4'b0001, di); // Read from address 1
        if (dpo !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Expected 0xAA at address 1, got %h", dpo);
        end

        // Test Case 2: Write last, then read first
        write_data(4'b0000, 8'hBB); // Write 0xBB to address 0
        #10; // Wait for sufficient time to ensure write has settled
        read_data(4'b0000, di); // Read from address 0
        if (dpo !== 8'hBB) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Expected 0xBB at address 0, got %h", dpo);
        end

        // If all checks pass
        $display("PASS: [REQ_READ_WRITE_INDEPENDENCE]");
        $finish;
    end

endmodule
