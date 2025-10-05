`timescale 1ns / 1ps

module tb_barrel_shifter;

    localparam Data_Width = 8;
    localparam CLK_PERIOD = 10;

    reg                                 tb_clk;
    reg                                 tb_rst_n;
    reg  [Data_Width-1:0]               tb_data_in;
    reg  [$clog2(Data_Width)-1:0]       tb_shift_amount;
    reg  [1:0]                          tb_shift_type;
    wire [Data_Width-1:0]               tb_data_out;

    integer error_count = 0;
    integer test_count = 0;

    barrel_shifter #(.Data_Width(Data_Width)) dut (
        .clk(tb_clk),
        .rst_n(tb_rst_n),
        .data_in(tb_data_in),
        .shift_amount(tb_shift_amount),
        .shift_type(tb_shift_type),
        .data_out(tb_data_out)
    );

    always #(CLK_PERIOD / 2) tb_clk = ~tb_clk;

    initial begin
        tb_clk = 0;
        
        apply_reset();
        run_directed_tests();
        run_random_tests(100);
        report_results();
        
        $finish;
    end

    task apply_reset;
        begin
            $display("\nApplying reset...");
            tb_rst_n = 1'b0;
            tb_data_in <= 0;
            tb_shift_amount <= 0;
            tb_shift_type <= 0;
            #(CLK_PERIOD * 2);
            tb_rst_n = 1'b1;
            $display("Reset released.");
        end
    endtask

    
    task run_directed_tests;
        begin
            $display("\n--- Running Directed Tests ---");
            apply_and_check(8'hC3, 3, 2'b00, 8'h18);
            apply_and_check(8'hA0, 2, 2'b01, 8'h28);
            apply_and_check(8'hC3, 2, 2'b10, 8'hF0);
            apply_and_check(8'hC3, 2, 2'b11, 8'hF0);
            apply_and_check(8'hAA, 0, 2'b00, 8'hAA);
            apply_and_check(8'hF0, 7, 2'b01, 8'h01);
        end
    endtask

    task run_random_tests(input integer num_tests);
        integer i;
        reg [Data_Width-1:0]      rand_data_in;
        reg [$clog2(Data_Width)-1:0] rand_shift_amount;
        reg [1:0]                   rand_shift_type;
        reg [Data_Width-1:0]      expected_out;
        begin
            $display("\n--- Running %0d Random Tests ---", num_tests);
            for (i = 0; i < num_tests; i = i + 1) begin
                
                rand_data_in      = $random;
                rand_shift_amount = $urandom_range(0, Data_Width - 1);
                rand_shift_type   = $urandom_range(0, 3);
                
                case (rand_shift_type)
                    2'b00:  expected_out = rand_data_in << rand_shift_amount;
                    2'b01:  expected_out = rand_data_in >> rand_shift_amount;
                    2'b10:  expected_out = $signed(rand_data_in) >>> rand_shift_amount;
                    2'b11:  expected_out = (rand_data_in >> rand_shift_amount) | (rand_data_in << (Data_Width - rand_shift_amount));
                    default: expected_out = rand_data_in;
                endcase

                @(posedge tb_clk);
                tb_data_in      <= rand_data_in;
                tb_shift_amount <= rand_shift_amount;
                tb_shift_type   <= rand_shift_type;
                
                @(posedge tb_clk);
                
                #1; 
                
                test_count = test_count + 1;
                if (tb_data_out !== expected_out) begin
                    $error("RANDOM MISMATCH! Test #%0d: In=0x%h, Amt=%d, Type=%b => Out=0x%h, Expected=0x%h",
                        test_count, rand_data_in, rand_shift_amount, rand_shift_type, tb_data_out, expected_out);
                    error_count = error_count + 1;
                end
            end
        end
    endtask
    
    task apply_and_check(input [Data_Width-1:0] din, input [$clog2(Data_Width)-1:0] sa, input [1:0] st, input [Data_Width-1:0] expected);
        begin
            @(posedge tb_clk);
            tb_data_in      <= din;
            tb_shift_amount <= sa;
            tb_shift_type   <= st;
            
            @(posedge tb_clk);

            #1;
            
            test_count = test_count + 1;
            if (tb_data_out !== expected) begin
                $error("DIRECTED MISMATCH! Test #%0d: In=0x%h, Amt=%d, Type=%b => Out=0x%h, Expected=0x%h",
                    test_count, din, sa, st, tb_data_out, expected);
                error_count = error_count + 1;
            end
        end
    endtask

    task report_results;
        begin
        
            $display("Test Summary");
            $display("Total Tests: %0d", test_count);
            $display("Errors:      %0d", error_count);
            if (error_count == 0) begin
                $display("Result: PASS");
            end else begin
                $display("Result: FAIL");
            end
           
        end
    endtask

endmodule